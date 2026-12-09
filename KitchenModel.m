#import "KitchenModel.h"
#include <math.h>
NSArray *KAModules(void) { return @[@"Timers",@"Recipes",@"Music",@"Shopping",@"Converter",@"Clock"]; }
double KAConvert(double v, NSInteger mode) {
    switch(mode) { case 0: return v/28.349523125; case 1: return v*28.349523125;
    case 2: return v/28.4130625; case 3: return v*28.4130625;
    case 4: return v*9.0/5.0+32; case 5: return (v-32)*5.0/9.0; default: return NAN; }
}
@interface KitchenModel ()
@property(nonatomic,strong) id<LIKSettings> settings;
@property(nonatomic,strong,readwrite) NSMutableArray *tiles,*timers,*recipes,*shopping;
@end
@implementation KitchenModel
- (NSMutableArray *)load:(NSString *)key {
    id value=[self.settings objectForKey:key];
    NSMutableArray *result=[NSMutableArray array];
    if ([value isKindOfClass:[NSArray class]]) for(id item in value)
        if ([item isKindOfClass:[NSDictionary class]]) [result addObject:[item mutableCopy]];
    return result;
}
- (instancetype)initWithSettings:(id<LIKSettings>)settings {
    if ((self=[super init])) {
        self.settings=settings; self.tiles=[self load:@"tiles"]; self.timers=[self load:@"timers"];
        self.recipes=[self load:@"recipes"]; self.shopping=[self load:@"shopping"];
        if (![settings objectForKey:@"tiles"]) for(NSString *name in @[@"Timers",@"Recipes",@"Music",@"Clock"]) [self addTile:name];
    } return self;
}
- (void)save {
    [self.settings setObject:self.tiles forKey:@"tiles"]; [self.settings setObject:self.timers forKey:@"timers"];
    [self.settings setObject:self.recipes forKey:@"recipes"]; [self.settings setObject:self.shopping forKey:@"shopping"];
}
- (NSMutableDictionary *)tile:(NSString *)name {
    for(NSMutableDictionary *tile in self.tiles) if ([tile[@"name"] isEqual:name]) return tile; return nil;
}
- (BOOL)addTile:(NSString *)name {
    if (![KAModules() containsObject:name] || [self tile:name]) return NO;
    [self.tiles addObject:[@{@"name":name,@"w":@1,@"h":@1} mutableCopy]]; [self save]; return YES;
}
- (void)removeTile:(NSString *)name { id t=[self tile:name]; if(t) { [self.tiles removeObject:t]; [self save]; } }
- (void)resizeTile:(NSString *)name width:(NSInteger)w height:(NSInteger)h {
    NSMutableDictionary *t=[self tile:name]; if(t) { t[@"w"]=@(MAX(1,MIN(2,w))); t[@"h"]=@(MAX(1,MIN(2,h))); [self save]; }
}
- (void)moveTile:(NSString *)name by:(NSInteger)offset {
    id t=[self tile:name]; if(!t) return; NSInteger i=[self.tiles indexOfObjectIdenticalTo:t],j=i+offset;
    if(j>=0 && j<(NSInteger)self.tiles.count) { [self.tiles exchangeObjectAtIndex:i withObjectAtIndex:j]; [self save]; }
}
- (NSMutableDictionary *)addTimer:(NSString *)name seconds:(NSInteger)s now:(NSDate *)now {
    if(s<1 || s>86400 || self.timers.count>=12 || !name.length) return nil;
    NSMutableDictionary *t=[@{@"id":[[NSUUID UUID] UUIDString],@"name":name,@"deadline":[now dateByAddingTimeInterval:s],@"remaining":@(s),@"running":@YES,@"done":@NO} mutableCopy];
    [self.timers addObject:t]; [self save]; return t;
}
- (NSInteger)remaining:(NSDictionary *)t now:(NSDate *)now {
    return [t[@"running"] boolValue] ? MAX(0,(NSInteger)ceil([t[@"deadline"] timeIntervalSinceDate:now])) : [t[@"remaining"] integerValue];
}
- (void)toggleTimer:(NSMutableDictionary *)t now:(NSDate *)now {
    if([t[@"done"] boolValue]) return;
    NSInteger s=[self remaining:t now:now]; if(!s) return;
    if([t[@"running"] boolValue]) { t[@"remaining"]=@(s); t[@"running"]=@NO; }
    else { t[@"deadline"]=[now dateByAddingTimeInterval:s]; t[@"running"]=@YES; } [self save];
}
- (void)removeTimer:(NSMutableDictionary *)t { [self.timers removeObjectIdenticalTo:t]; [self save]; }
- (NSArray *)finishTimersAt:(NSDate *)now {
    NSMutableArray *ended=[NSMutableArray array]; for(NSMutableDictionary *t in self.timers)
        if([t[@"running"] boolValue] && [self remaining:t now:now]==0) { t[@"running"]=@NO; t[@"remaining"]=@0; t[@"done"]=@YES; [ended addObject:t]; }
    if(ended.count) [self save]; return ended;
}
@end
