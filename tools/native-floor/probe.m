#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <sys/sysctl.h>
@interface NSObject (CBReadOnly)
- (id)copyPropertyForKey:(NSString *)key;
- (id)copyPropertyForKey:(NSString *)key andDisplay:(unsigned long long)d;
@end

// Read-only. Never query display-specific properties on a non-DFR display.
int main(void) {
  @autoreleasepool {
    char model[128] = {0};
    size_t size = sizeof model;
    sysctlbyname("hw.model", model, &size, NULL, 0);
    printf("%s %s\n",model,NSProcessInfo.processInfo.operatingSystemVersionString.UTF8String);
    if (!dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness",RTLD_NOW)) return 1;
    id cb = [NSClassFromString(@"BrightnessSystemClient") new];
    if (![cb respondsToSelector:@selector(copyPropertyForKey:)] ||
        ![cb respondsToSelector:@selector(copyPropertyForKey:andDisplay:)]) return 1;
    id list = [cb copyPropertyForKey:@"CBDisplayList"];
    id ids = [list isKindOfClass:NSDictionary.class] ? list[@"CBDisplayDeviceIDs"] : nil;
    if (![ids isKindOfClass:NSArray.class]) { puts("No CoreBrightness display list."); return 2; }
    for (id ident in ids) {
      if (![ident isKindOfClass:NSNumber.class] || [ident longLongValue] <= 0) continue;
      unsigned long long display = [ident unsignedLongLongValue];
      id type = [cb copyPropertyForKey:@"CBDisplayType" andDisplay:display];
      if (![type isKindOfClass:NSNumber.class] || [type intValue] != 3) continue;
      puts("Touch Bar confirmed (CBDisplayType 3)");
      for (NSString *key in @[@"DisplayBrightnessAuto",@"DisplayBrightness",@"DisplayBrightnessMin",
          @"DisplayBrightnessMax",@"DisplayPanelLuminanceMin",@"DisplayProductLuminanceMin",
          @"BrightnessMinPhysicalWithFade",@"MinNits",@"VirtualBrightnessLimits",
          @"BrightnessRestrictions",@"DisplayBrightnessFactor",@"ALSCurveInfo"]) {
        @try {
          id value = [cb copyPropertyForKey:key andDisplay:display];
          printf("%s = %s\n",key.UTF8String,value ? [[value description] UTF8String] : "(unavailable)");
        } @catch (NSException *exception) {
          printf("%s = error %s\n",key.UTF8String,exception.name.UTF8String);
        }
      }
      return 0;
    }
    puts("No confirmed CoreBrightness Touch Bar. No floor properties queried.");
    return 2;
  }
}
