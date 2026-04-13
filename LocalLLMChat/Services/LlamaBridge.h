#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^LlamaTokenCallback)(NSString * _Nullable token, BOOL isDone, NSString * _Nullable error);

/// Objective-C++ wrapper around llama.cpp
/// This class provides a clean interface between Swift and the C++ llama.cpp library
@interface LlamaBridge : NSObject

/// Load a GGUF model file from disk
/// @param path Full path to the .gguf model file
/// @return YES if model loaded successfully
+ (BOOL)loadModel:(NSString *)path;

/// Run inference with the loaded model
/// @param prompt The formatted prompt string
/// @param maxTokens Maximum tokens to generate
/// @param callback Called for each generated token; isDone=YES signals completion
+ (void)runInference:(NSString *)prompt
           maxTokens:(int)maxTokens
            callback:(LlamaTokenCallback)callback;

/// Unload the current model and free memory
+ (void)unloadModel;

/// Get current model memory usage in MB
+ (NSInteger)modelMemoryUsageMB;

@end

NS_ASSUME_NONNULL_END
