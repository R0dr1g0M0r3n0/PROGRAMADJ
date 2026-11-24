#import <Foundation/Foundation.h>
#import <Security/Security.h>

static NSString *requirementForIdentifier(NSString *identifier, NSString *team) {
    return [NSString stringWithFormat:
        @"anchor apple generic and identifier \"%@\" and certificate leaf[subject.OU] = \"%@\"",
        identifier, team];
}

extern "C" NSString *AFVerifiedPeerRequirementForSelfIdentifier(NSString *selfIdentifier, NSString *peerIdentifier) {
    SecCodeRef selfCode = nullptr;
    if (SecCodeCopySelf(kSecCSDefaultFlags, &selfCode) != errSecSuccess) {
        return nil;
    }

    CFDictionaryRef information = nullptr;
    if (SecCodeCopySigningInformation(selfCode, kSecCSSigningInformation, &information) != errSecSuccess) {
        CFRelease(selfCode);
        return nil;
    }

    NSDictionary *signing = CFBridgingRelease(information);
    id identifierValue = signing[(__bridge NSString *)kSecCodeInfoIdentifier];
    id teamValue = signing[(__bridge NSString *)kSecCodeInfoTeamIdentifier];
    NSString *identifier = [identifierValue isKindOfClass:NSString.class] ? identifierValue : nil;
    NSString *team = [teamValue isKindOfClass:NSString.class] ? teamValue : nil;
    NSString *selfRequirementText = [identifier isEqualToString:selfIdentifier] && team
        ? requirementForIdentifier(selfIdentifier, team) : nil;
    NSString *peerRequirementText = selfRequirementText ? requirementForIdentifier(peerIdentifier, team) : nil;

    SecRequirementRef selfRequirement = nullptr;
    bool valid = selfRequirementText && peerRequirementText &&
        SecRequirementCreateWithString((__bridge CFStringRef)selfRequirementText,
                                      kSecCSDefaultFlags, &selfRequirement) == errSecSuccess &&
        SecCodeCheckValidity(selfCode, kSecCSNoNetworkAccess, selfRequirement) == errSecSuccess;
    if (selfRequirement) {
        CFRelease(selfRequirement);
    }
    CFRelease(selfCode);
    return valid ? peerRequirementText : nil;
}

extern "C" void AFAllowListenerEndpointArgument(NSXPCInterface *interface) {
    NSSet *classes = [NSSet setWithObject:NSXPCListenerEndpoint.class];
    [interface setClasses:classes
              forSelector:@selector(registerAppEndpoint:withReply:)
            argumentIndex:0
                  ofReply:NO];
}
