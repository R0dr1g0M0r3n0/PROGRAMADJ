#pragma once

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@protocol AFLaunchAgentRegistrationProtocol
- (void)registerAppEndpoint:(NSXPCListenerEndpoint *)endpoint withReply:(void (^)(void))reply;
@end

@protocol AFLaunchAgentCommandProtocol
- (void)submitCommand:(NSData *)request withReply:(void (^)(NSData *response))reply;
@end

@protocol AFAppCommandEndpointProtocol
- (void)submitCommand:(NSData *)request withReply:(void (^)(NSData *response))reply;
@end

NS_ASSUME_NONNULL_END
