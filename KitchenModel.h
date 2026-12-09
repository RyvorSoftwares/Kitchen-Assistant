#import <Foundation/Foundation.h>
#import "LIKCore.h"

NSArray *KAModules(void);
double KAConvert(double value, NSInteger mode);

@interface KitchenModel : NSObject
@property(nonatomic, readonly) NSMutableArray *tiles;
@property(nonatomic, readonly) NSMutableArray *timers;
@property(nonatomic, readonly) NSMutableArray *recipes;
@property(nonatomic, readonly) NSMutableArray *shopping;
- (instancetype)initWithSettings:(id<LIKSettings>)settings;
- (void)save;
- (BOOL)addTile:(NSString *)name;
- (void)removeTile:(NSString *)name;
- (void)resizeTile:(NSString *)name width:(NSInteger)width height:(NSInteger)height;
- (void)moveTile:(NSString *)name by:(NSInteger)offset;
- (NSMutableDictionary *)addTimer:(NSString *)name seconds:(NSInteger)seconds now:(NSDate *)now;
- (NSInteger)remaining:(NSDictionary *)timer now:(NSDate *)now;
- (void)toggleTimer:(NSMutableDictionary *)timer now:(NSDate *)now;
- (void)removeTimer:(NSMutableDictionary *)timer;
- (NSArray *)finishTimersAt:(NSDate *)now;
@end
