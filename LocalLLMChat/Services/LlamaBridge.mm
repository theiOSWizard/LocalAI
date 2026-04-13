#import "LlamaBridge.h"

// Import the llama framework header exposed by the Swift package's XCFramework.
#import <llama/llama.h>
#include <string>
#include <vector>
#include <thread>

static llama_model * s_model = nullptr;
static llama_context * s_ctx = nullptr;
static dispatch_queue_t s_inferenceQueue;

static double deviceMemoryGB() {
    return (double)[[NSProcessInfo processInfo] physicalMemory] / (1024.0 * 1024.0 * 1024.0);
}

static void addTokenToBatch(llama_batch & batch, llama_token token, llama_pos pos, bool needsLogits) {
    const int index = batch.n_tokens;
    batch.token[index] = token;
    batch.pos[index] = pos;
    batch.n_seq_id[index] = 1;
    batch.seq_id[index][0] = 0;
    batch.logits[index] = needsLogits ? 1 : 0;
    batch.n_tokens++;
}

@implementation LlamaBridge

+ (void)initialize {
    if (self == [LlamaBridge class]) {
        s_inferenceQueue = dispatch_queue_create("com.localllmchat.inference", DISPATCH_QUEUE_SERIAL);
        // Initialize llama backend once
        llama_backend_init();
    }
}

+ (BOOL)loadModel:(NSString *)path {
    // Unload any existing model first
    [self unloadModel];
    
    const char * modelPath = [path UTF8String];
    
    // Model parameters
    llama_model_params modelParams = llama_model_default_params();
    const double totalMemoryGB = deviceMemoryGB();

    if (totalMemoryGB <= 4.5) {
        modelParams.n_gpu_layers = 8;
    } else if (totalMemoryGB <= 6.5) {
        modelParams.n_gpu_layers = 16;
    } else {
        modelParams.n_gpu_layers = 24;
    }
    
    s_model = llama_model_load_from_file(modelPath, modelParams);
    if (!s_model) {
        NSLog(@"[LlamaBridge] Failed to load model: %@", path);
        return NO;
    }
    
    // Context parameters
    llama_context_params ctxParams = llama_context_default_params();
    if (totalMemoryGB <= 4.5) {
        ctxParams.n_ctx = 2048;
        ctxParams.n_batch = 64;
        ctxParams.n_ubatch = 64;
    } else if (totalMemoryGB <= 6.5) {
        ctxParams.n_ctx = 3072;
        ctxParams.n_batch = 128;
        ctxParams.n_ubatch = 128;
    } else {
        ctxParams.n_ctx = 4096;
        ctxParams.n_batch = 256;
        ctxParams.n_ubatch = 256;
    }
    ctxParams.n_threads = (int)[[NSProcessInfo processInfo] activeProcessorCount];
    ctxParams.n_threads_batch = ctxParams.n_threads;
    
    s_ctx = llama_init_from_model(s_model, ctxParams);
    if (!s_ctx) {
        NSLog(@"[LlamaBridge] Failed to create context");
        llama_model_free(s_model);
        s_model = nullptr;
        return NO;
    }
    
    NSLog(@"[LlamaBridge] Model loaded successfully: %@", path);
    return YES;
}

+ (void)runInference:(NSString *)prompt
           maxTokens:(int)maxTokens
            callback:(LlamaTokenCallback)callback {
    
    if (!s_model || !s_ctx) {
        callback(nil, YES, @"Model not loaded");
        return;
    }
    
    dispatch_async(s_inferenceQueue, ^{
        const std::string promptStr = [prompt UTF8String];
        const llama_vocab * vocab = llama_model_get_vocab(s_model);
        
        // Tokenize the prompt
        const int nCtx = llama_n_ctx(s_ctx);
        const int nPromptTokensMax = nCtx - 4;
        
        std::vector<llama_token> promptTokens(nPromptTokensMax);
        int nPromptTokens = llama_tokenize(
            vocab,
            promptStr.c_str(),
            (int)promptStr.size(),
            promptTokens.data(),
            (int)promptTokens.size(),
            true,  // add BOS
            true   // special tokens
        );
        
        if (nPromptTokens < 0) {
            callback(nil, YES, @"Failed to tokenize prompt");
            return;
        }
        
        promptTokens.resize(nPromptTokens);
        
        // Reset the KV cache
        llama_memory_clear(llama_get_memory(s_ctx), true);
        
        // Create a batch for prompt processing
        llama_batch batch = llama_batch_init((int32_t)promptTokens.size(), 0, 1);
        batch.n_tokens = 0;
        
        // Add prompt tokens to batch
        for (int i = 0; i < nPromptTokens; i++) {
            addTokenToBatch(batch, promptTokens[i], i, false);
        }
        // Mark last token as needing logits
        batch.logits[batch.n_tokens - 1] = 1;
        
        // Process the prompt
        if (llama_decode(s_ctx, batch) != 0) {
            llama_batch_free(batch);
            callback(nil, YES, @"Failed to process prompt");
            return;
        }
        
        llama_batch_free(batch);
        
        // Sampling parameters
        llama_sampler * sampler = llama_sampler_chain_init(llama_sampler_chain_default_params());
        llama_sampler_chain_add(sampler, llama_sampler_init_penalties(128, 1.12f, 0.0f, 0.0f));
        llama_sampler_chain_add(sampler, llama_sampler_init_top_p(0.9f, 1));
        llama_sampler_chain_add(sampler, llama_sampler_init_temp(0.7f));
        llama_sampler_chain_add(sampler, llama_sampler_init_dist(LLAMA_DEFAULT_SEED));
        
        // Generate tokens
        int nCur = nPromptTokens;
        int nGenerated = 0;
        
        const llama_token eosToken = llama_vocab_eos(vocab);
        const llama_token eotToken = llama_vocab_eot(vocab);
        
        while (nGenerated < maxTokens) {
            // Sample next token
            llama_token newToken = llama_sampler_sample(sampler, s_ctx, -1);
            
            // Check for end of generation
            if (newToken == eosToken || newToken == eotToken || llama_vocab_is_eog(vocab, newToken)) {
                break;
            }
            
            // Convert token to string
            char buf[256] = {0};
            int n = llama_token_to_piece(vocab, newToken, buf, sizeof(buf), 0, true);
            if (n <= 0 || n >= (int)sizeof(buf)) break;
            
            buf[n] = '\0';
            NSString * tokenStr = [NSString stringWithUTF8String:buf];
            if (tokenStr) {
                callback(tokenStr, NO, nil);
            }
            
            // Prepare next batch
            llama_batch nextBatch = llama_batch_init(1, 0, 1);
            nextBatch.n_tokens = 0;
            addTokenToBatch(nextBatch, newToken, nCur, true);
            
            if (llama_decode(s_ctx, nextBatch) != 0) {
                llama_batch_free(nextBatch);
                break;
            }
            
            llama_batch_free(nextBatch);
            nCur++;
            nGenerated++;
        }
        
        llama_sampler_free(sampler);
        callback(nil, YES, nil); // Signal completion
    });
}

+ (void)unloadModel {
    if (s_ctx) {
        llama_free(s_ctx);
        s_ctx = nullptr;
    }
    if (s_model) {
        llama_model_free(s_model);
        s_model = nullptr;
    }
    NSLog(@"[LlamaBridge] Model unloaded");
}

+ (NSInteger)modelMemoryUsageMB {
    if (!s_model) return 0;
    return (NSInteger)(llama_model_size(s_model) / (1024 * 1024));
}

@end
