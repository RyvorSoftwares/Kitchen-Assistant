#import <Foundation/Foundation.h>
#import "KitchenModel.h"
#include <assert.h>
#include <math.h>
int main(void){@autoreleasepool {
    NSString *suite=[[NSUUID UUID] UUIDString];NSUserDefaults *d=[[NSUserDefaults alloc] initWithSuiteName:suite];
    id<LIKSettings> settings=[[LIKPreferences alloc] initWithDefaults:d namespace:@"test"];
    KitchenModel *m=[[KitchenModel alloc] initWithSettings:settings];assert(m.tiles.count==4);
    assert(![m addTile:@"Timers"]);assert(![m addTile:@"Unknown"]);assert([m addTile:@"Shopping"]);
    [m resizeTile:@"Timers" width:9 height:0];assert([m.tiles[0][@"w"] integerValue]==2);assert([m.tiles[0][@"h"] integerValue]==1);
    [m moveTile:@"Timers" by:1];assert([m.tiles[1][@"name"] isEqual:@"Timers"]);
    NSDate *start=[NSDate dateWithTimeIntervalSince1970:1000];NSMutableDictionary *t=[m addTimer:@"Pasta" seconds:60 now:start];
    assert([m remaining:t now:[start dateByAddingTimeInterval:10]]==50);
    [m toggleTimer:t now:[start dateByAddingTimeInterval:10]];assert([m remaining:t now:[start dateByAddingTimeInterval:500]]==50);
    [m toggleTimer:t now:[start dateByAddingTimeInterval:500]];assert([m finishTimersAt:[start dateByAddingTimeInterval:549]].count==0);
    assert([m finishTimersAt:[start dateByAddingTimeInterval:550]].count==1);assert([m finishTimersAt:[start dateByAddingTimeInterval:551]].count==0);
    [m removeTile:@"Timers"];KitchenModel *again=[[KitchenModel alloc] initWithSettings:settings];assert(again.timers.count==1);assert([again.timers[0][@"done"] boolValue]);
    assert(again.tiles.count==4);assert(fabs(KAConvert(100,4)-212)<.001);assert(fabs(KAConvert(28.4130625,2)-1)<.001);
    [d removePersistentDomainForName:suite];NSLog(@"Kitchen model tests passed");
}return 0;}
