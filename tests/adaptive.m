// Run from the repository root with bash tests/adaptive.sh.
// Simulated CoreBrightness and sensor only. No hardware writes.
#define main tbkeep_main
#include "../tbkeep.m"
#undef main
#include <assert.h>

@interface MockDisplay : NSObject
@property double level;
@property BOOL native, fail;
@property int writes;
@property double quantization;
@end
@implementation MockDisplay
- (id)copyPropertyForKey:(id)key andDisplay:(unsigned long long)display {
  if ([key isEqual:@"CBDisplayType"]) return @3;
  if ([key isEqual:@"DisplayBrightnessAuto"]) return @(self.native);
  return @{@"Brightness":@(self.level)};
}
- (BOOL)setProperty:(id)value withKey:(id)key andDisplay:(unsigned long long)display {
  if ([key isEqual:@"DisplayBrightnessAuto"]) { self.native = [value boolValue]; return YES; }
  self.writes++;
  if (self.fail) return NO;
  double target = [value[@"Brightness"] doubleValue];
  assert(target >= 0.60 && target <= 1);
  if (target == 1) self.level = 0.9909091;
  else if (fabs(target - 0.679588) < 0.000001) self.level = 0.672353;
  else self.level = target - self.quantization;
  return YES;
}
@end

@interface MockIdle : NSObject
@property int display;
@property long long step;
@end
@implementation MockIdle
- (int)getDFRDisplayID { return self.display; }
- (long long)getDimmingStep { return self.step; }
@end

@interface Simulation : Keeper
@property double lux;
@end
@implementation Simulation
- (double)adaptiveLux { return self.lux; }
@end

int main(void) {
  @autoreleasepool {
    assert(getenv("TBKEEP_DIR") && *getenv("TBKEEP_DIR"));
    assert(SaveLevel(@"0.60", @"adaptive") && WriteSetting(@"dim", @"keep"));
    MockDisplay *panel = [MockDisplay new];
    MockIdle *idle = [MockIdle new];
    idle.display = 88;
    idle.step = 1;
    Simulation *k = [Simulation new];
    k.brightness = (id)panel;
    k.dimming = (id)idle;
    panel.level = 0.60;
    for (NSNumber *lux in @[@2000, @25, @11, @14]) {
      k.lux = lux.doubleValue;
      for (int i=0; i<20; ++i) [k enforce:@"check"];
      int writes = panel.writes;
      for (int i=0; i<10; ++i) [k enforce:@"check"];
      assert(writes == panel.writes);
      assert(fabs(panel.level - AmbientTarget(.60,k.lux)) <= .012);
      printf("%.0f lux settled at %.6f, no repeat writes\n", k.lux, panel.level);
    }
    int writes = panel.writes;
    for (int i=0; i<20; ++i) { k.lux = i%2 ? 13 : 16; [k enforce:@"check"]; }
    assert(panel.writes == writes);
    k.lux = 100;
    for (int i=0; i<10; ++i) [k enforce:@"check"];
    assert(fabs(panel.level-.8)<1e-6);
    k.lux = NAN;
    [k enforce:@"check"];
    assert(fabs(panel.level-.775)<1e-6);
    for (int i=0; i<10; ++i) [k enforce:@"check"];
    assert(fabs(panel.level-.60)<1e-6);
    k.lux = 25;
    for (int i=0; i<8; ++i) [k enforce:@"check"];
    writes = panel.writes;
    panel.level = 0.671;
    [k enforce:@"check"];
    assert(panel.writes == ++writes);
    [k enforce:@"wake"];
    assert(panel.writes == ++writes);
    idle.display++;
    [k enforce:@"check"];
    assert(panel.writes == ++writes);
    idle.step = 4;
    [k tick];
    panel.level = .25;
    idle.step = 1;
    [k tick];
    assert(panel.level >= .60);
    k.lux = 0;
    panel.level = .599;
    panel.quantization = .007;
    for(int i=0;i<5;i++) [k enforce:@"check"];
    assert(panel.level >= .60);
    writes = panel.writes;
    [k enforce:@"check"];
    assert(panel.writes == writes);
    panel.fail = YES;
    panel.level = .3;
    [k enforce:@"check"];
    panel.fail = NO;
    [k enforce:@"check"];
    assert(panel.writes == writes+2);
    assert(SaveLevel(@"1.00", @"adaptive"));
    [k enforce:@"check"];
    writes = panel.writes;
    for (int i=0; i<10; i++) [k enforce:@"check"];
    assert(panel.level == 0.9909091 && panel.writes == writes);
    puts("PASS: jitter, missing sensor, wake, display, external changes, floor and retries");
  }
}
