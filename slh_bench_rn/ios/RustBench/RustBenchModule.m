#import <React/RCTBridgeModule.h>
#import "slh_bench_ffi.h"

@interface RustBenchModule : NSObject <RCTBridgeModule>
@end

@implementation RustBenchModule

RCT_EXPORT_MODULE(RustBench)

RCT_REMAP_METHOD(runBench,
                 runBenchWithResolver:(RCTPromiseResolveBlock)resolve
                 rejecter:(RCTPromiseRejectBlock)reject)
{
    char *output = slh_bench_run();
    if (output == NULL) {
        reject(@"bench_error", @"Rust bench returned null output", nil);
        return;
    }

    NSString *result = [NSString stringWithUTF8String:output];
    slh_bench_free(output);

    if (result == nil) {
        reject(@"bench_error", @"Failed to decode bench output", nil);
        return;
    }

    resolve(result);
}

@end
