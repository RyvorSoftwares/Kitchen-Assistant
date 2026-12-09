#import <UIKit/UIKit.h>
#import <MediaPlayer/MediaPlayer.h>
#import <AudioToolbox/AudioToolbox.h>
#import "KitchenModel.h"
#import <QuartzCore/QuartzCore.h>
#include <math.h>
static UIColor *bg(void){return [UIColor colorWithRed:.07 green:.09 blue:.11 alpha:1];}
static UIColor *panel(void){return [UIColor colorWithRed:.13 green:.16 blue:.19 alpha:1];}
static UIColor *accent(void){return [UIColor colorWithRed:.45 green:.84 blue:.69 alpha:1];}
static UIColor *muted(void){return [UIColor colorWithWhite:.74 alpha:1];}
static NSString *duration(NSInteger s){return [NSString stringWithFormat:@"%02ld:%02ld:%02ld",(long)(s/3600),(long)(s/60%60),(long)(s%60)];}
@interface KitchenVC : UIViewController <MPMediaPickerControllerDelegate>
@property(nonatomic,strong) KitchenModel *model;
@property(nonatomic,strong) UIScrollView *grid;
@property(nonatomic,strong) UILabel *timerLabel,*clockLabel,*musicLabel;
@property(nonatomic,strong) NSTimer *ticker;
@property(nonatomic,strong) NSDateFormatter *clockFormat;
@property(nonatomic,strong) MPMusicPlayerController *player;
@property(nonatomic) BOOL editingLayout;
@property(nonatomic) CGSize lastSize;
@property(nonatomic) CGFloat dragW,dragH;
@end
@implementation KitchenVC
- (BOOL)prefersStatusBarHidden{return YES;}
- (void)viewDidLoad {
    [super viewDidLoad]; self.view.backgroundColor=bg();
    self.model=[[KitchenModel alloc] initWithSettings:[[LIKPreferences alloc] initWithDefaults:[NSUserDefaults standardUserDefaults] namespace:@"kitchen.v1"]];
    self.player=[MPMusicPlayerController systemMusicPlayer];
    self.clockFormat=[NSDateFormatter new]; self.clockFormat.dateFormat=@"HH:mm";
    self.ticker=[NSTimer scheduledTimerWithTimeInterval:1 target:self selector:@selector(tick) userInfo:nil repeats:YES];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(tick) name:UIApplicationDidBecomeActiveNotification object:nil];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews]; if(!CGSizeEqualToSize(self.lastSize,self.view.bounds.size)){self.lastSize=self.view.bounds.size; [self rebuild];}
}
- (UILabel *)label:(NSString *)text size:(CGFloat)size frame:(CGRect)frame in:(UIView *)parent {
    UILabel *l=[[UILabel alloc] initWithFrame:frame]; l.text=text; l.textColor=[UIColor whiteColor]; l.font=[UIFont systemFontOfSize:size]; l.numberOfLines=0; [parent addSubview:l]; return l;
}
- (UIButton *)button:(NSString *)title frame:(CGRect)frame in:(UIView *)parent action:(SEL)action {
    UIButton *b=[UIButton buttonWithType:UIButtonTypeSystem]; b.frame=frame; [b setTitle:title forState:UIControlStateNormal]; [b setTitleColor:accent() forState:UIControlStateNormal]; b.titleLabel.font=[UIFont boldSystemFontOfSize:17]; b.titleLabel.adjustsFontSizeToFitWidth=YES; b.backgroundColor=[UIColor colorWithWhite:1 alpha:.07]; b.layer.cornerRadius=9; [b addTarget:self action:action forControlEvents:UIControlEventTouchUpInside]; [parent addSubview:b]; return b;
}
- (void)rebuild {
    for(UIView *v in [self.view.subviews copy]) [v removeFromSuperview];
    self.timerLabel=nil; self.clockLabel=nil; self.musicLabel=nil;
    CGFloat w=self.view.bounds.size.width,h=self.view.bounds.size.height;
    [self label:@"Kitchen" size:32 frame:CGRectMake(20,10,w-260,54) in:self.view];
    [self button:self.editingLayout?@"Done":@"Edit layout" frame:CGRectMake(w-146,14,126,44) in:self.view action:@selector(edit)];
    if(self.editingLayout) [self button:@"+ Tile" frame:CGRectMake(w-248,14,92,44) in:self.view action:@selector(addTile)];
    self.grid=[[UIScrollView alloc] initWithFrame:CGRectMake(0,76,w,MAX(0,h-144))]; [self.view addSubview:self.grid];
    CGFloat gap=12, col=(w-3*gap)/2, unit=238, x=gap,y=0,rowHeight=0; NSInteger used=0;
    for(NSDictionary *tile in self.model.tiles){
        NSInteger span=MAX(1,MIN(2,[tile[@"w"] integerValue])), rows=MAX(1,MIN(2,[tile[@"h"] integerValue]));
        if(used+span>2){y+=rowHeight+gap;used=0;rowHeight=0;}
        x=gap+used*(col+gap); CGFloat tw=span*col+(span-1)*gap,th=rows*unit+(rows-1)*gap;
        [self renderTile:tile frame:CGRectMake(x,y,tw,th)];
        rowHeight=MAX(rowHeight,th);used+=span;
        if(used==2){y+=rowHeight+gap;used=0;rowHeight=0;}
    }
    self.grid.contentSize=CGSizeMake(w,y+rowHeight+gap);
    if(!self.model.tiles.count) [self label:@"No tiles. Edit layout to add kitchen apps." size:22 frame:CGRectMake(24,20,w-48,80) in:self.grid];
    NSArray *apps=KAModules(); CGFloat bw=(w-14)/apps.count;
    for(NSUInteger i=0;i<apps.count;i++){UIButton *b=[self button:apps[i] frame:CGRectMake(7+i*bw,h-60,bw-5,50) in:self.view action:@selector(openDock:)]; b.tag=i;}
    [self tick];
}
- (void)renderTile:(NSDictionary *)tile frame:(CGRect)frame {
    NSString *name=tile[@"name"]; UIView *v=[[UIView alloc] initWithFrame:frame]; v.backgroundColor=panel(); v.layer.cornerRadius=15; [self.grid addSubview:v];
    CGFloat w=frame.size.width,h=frame.size.height;
    [self label:name size:23 frame:CGRectMake(16,10,w-32,35) in:v];
    if(self.editingLayout){
        UILabel *hint=[self label:@"Move, remove or resize this section" size:17 frame:CGRectMake(16,52,w-32,50) in:v]; hint.textColor=muted();
        NSInteger index=[self.model.tiles indexOfObjectIdenticalTo:tile]; NSInteger tag=index*10;
        UIButton *earlier=[self button:@"Earlier" frame:CGRectMake(12,112,(w-36)/3,44) in:v action:@selector(tileAction:)]; earlier.tag=tag;
        UIButton *later=[self button:@"Later" frame:CGRectMake(18+(w-36)/3,112,(w-36)/3,44) in:v action:@selector(tileAction:)]; later.tag=tag+1;
        UIButton *remove=[self button:@"Remove" frame:CGRectMake(24+2*(w-36)/3,112,(w-36)/3,44) in:v action:@selector(tileAction:)]; remove.tag=tag+2;
        UILabel *handle=[self label:@"Drag to resize ↘" size:16 frame:CGRectMake(w-180,h-56,168,44) in:v];handle.textAlignment=NSTextAlignmentCenter;handle.backgroundColor=bg();handle.userInteractionEnabled=YES;handle.tag=index;
        UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(resize:)];[handle addGestureRecognizer:pan];
        handle.accessibilityLabel=@"Drag to resize tile"; UIButton *size=[self button:@"Size" frame:CGRectMake(12,h-56,80,44) in:v action:@selector(tileAction:)];size.tag=tag+3;
        return;
    }
    UILabel *summary=[self label:@"" size:25 frame:CGRectMake(16,48,w-32,h-112) in:v];summary.adjustsFontSizeToFitWidth=YES;summary.minimumScaleFactor=.6;
    if([name isEqual:@"Timers"]) self.timerLabel=summary;
    else if([name isEqual:@"Clock"]) {self.clockLabel=summary;summary.font=[UIFont monospacedDigitSystemFontOfSize:60 weight:UIFontWeightLight];}
    else if([name isEqual:@"Music"]) self.musicLabel=summary;
    else if([name isEqual:@"Recipes"]) summary.text=[NSString stringWithFormat:@"%lu saved recipes",(unsigned long)self.model.recipes.count];
    else if([name isEqual:@"Shopping"]) {NSUInteger n=0;for(NSDictionary *i in self.model.shopping) if(![i[@"done"] boolValue])n++;summary.text=[NSString stringWithFormat:@"%lu items to buy",(unsigned long)n];}
    else summary.text=@"Weight · volume · temperature";
    if([name isEqual:@"Music"]){
        CGFloat b=(w-40)/3;[self button:@"Choose" frame:CGRectMake(12,h-54,b,44) in:v action:@selector(pickMusic)];
        [self button:@"Play / pause" frame:CGRectMake(20+b,h-54,b,44) in:v action:@selector(toggleMusic)];
        [self button:@"Next" frame:CGRectMake(28+2*b,h-54,b,44) in:v action:@selector(nextMusic)];
    }else if(![name isEqual:@"Clock"]){
        UIButton *b=[self button:[name isEqual:@"Timers"]?@"Manage timers":@"Open" frame:CGRectMake(12,h-54,w-24,44) in:v action:@selector(openDock:)];b.tag=[KAModules() indexOfObject:name];
    }
}
- (void)edit {self.editingLayout=!self.editingLayout;[self rebuild];}
- (UIAlertController *)alert:(NSString *)title message:(NSString *)message {return [UIAlertController alertControllerWithTitle:title message:message preferredStyle:UIAlertControllerStyleAlert];}
- (void)show:(UIAlertController *)a {[self presentViewController:a animated:YES completion:nil];}
- (void)cancel:(UIAlertController *)a {[a addAction:[UIAlertAction actionWithTitle:@"Close" style:UIAlertActionStyleCancel handler:nil]];}
- (void)message:(NSString *)title text:(NSString *)text {UIAlertController *a=[self alert:title message:text];[self cancel:a];[self show:a];}
- (void)addTile {
    UIAlertController *a=[self alert:@"Add a kitchen app" message:nil];for(NSString *name in KAModules()){
        BOOL exists=NO;for(NSDictionary *t in self.model.tiles)if([t[@"name"] isEqual:name])exists=YES;
        if(!exists)[a addAction:[UIAlertAction actionWithTitle:name style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self.model addTile:name];[self rebuild];}]];
    }[self cancel:a];[self show:a];
}
- (void)tileAction:(UIButton *)b {
    NSInteger i=b.tag/10,action=b.tag%10;if(i>=(NSInteger)self.model.tiles.count)return;NSString *name=self.model.tiles[i][@"name"];
    if(action==0)[self.model moveTile:name by:-1];else if(action==1)[self.model moveTile:name by:1];else if(action==2)[self.model removeTile:name];
    else {
        UIAlertController *a=[self alert:@"Tile size" message:nil];
        for(NSInteger w=1;w<=2;w++) {
            for(NSInteger h=1;h<=2;h++) {
                [a addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%ld × %ld",(long)w,(long)h] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
                    [self.model resizeTile:name width:w height:h];
                    [self rebuild];
                }]];
            }
        }
        [self cancel:a];
        [self show:a];
        return;
    }
    [self rebuild];
}
- (void)resize:(UIPanGestureRecognizer *)pan {
    if(pan.state==UIGestureRecognizerStateBegan){self.dragW=pan.view.superview.frame.size.width;self.dragH=pan.view.superview.frame.size.height;self.grid.scrollEnabled=NO;}
    if(pan.state==UIGestureRecognizerStateEnded){NSInteger i=pan.view.tag;CGPoint d=[pan translationInView:self.grid];self.grid.scrollEnabled=YES;
        if(i<(NSInteger)self.model.tiles.count){CGFloat col=(self.view.bounds.size.width-36)/2;
            [self.model resizeTile:self.model.tiles[i][@"name"] width:(self.dragW+d.x>col*1.5?2:1) height:(self.dragH+d.y>357?2:1)];[self rebuild];}}
    if(pan.state==UIGestureRecognizerStateCancelled||pan.state==UIGestureRecognizerStateFailed)self.grid.scrollEnabled=YES;
}
- (void)openDock:(UIButton *)b {switch(b.tag){case 0:[self timers];break;case 1:[self recipes];break;case 2:[self music];break;case 3:[self shopping];break;case 4:[self converter];break;case 5:[self message:@"Clock" text:[self.clockFormat stringFromDate:[NSDate date]]];break;}}
- (void)tick {
    NSDate *now=[NSDate date];NSArray *ended=[self.model finishTimersAt:now];if(ended.count && [UIApplication sharedApplication].applicationState==UIApplicationStateActive) AudioServicesPlaySystemSound(1005);
    NSMutableArray *lines=[NSMutableArray array];for(NSDictionary *t in self.model.timers){NSString *s=[t[@"done"] boolValue]?@"DONE":duration([self.model remaining:t now:now]);[lines addObject:[NSString stringWithFormat:@"%@  %@%@",t[@"name"],s,[t[@"running"] boolValue]||[t[@"done"] boolValue]?@"":@" (paused)"]];if(lines.count==3)break;}
    self.timerLabel.text=lines.count?[lines componentsJoinedByString:@"\n"]:@"No active timers";
    self.clockLabel.text=[self.clockFormat stringFromDate:now];self.musicLabel.text=self.player.nowPlayingItem.title?:@"Choose music from this iPad";
}
- (void)schedule:(NSDictionary *)t {
    UIApplication *app=[UIApplication sharedApplication];for(UILocalNotification *n in app.scheduledLocalNotifications)if([n.userInfo[@"timer"] isEqual:t[@"id"]])[app cancelLocalNotification:n];
    if([t[@"running"] boolValue]){UILocalNotification *n=[UILocalNotification new];n.fireDate=t[@"deadline"];n.alertBody=[NSString stringWithFormat:@"%@ timer finished",t[@"name"]];n.soundName=UILocalNotificationDefaultSoundName;n.userInfo=@{@"timer":t[@"id"]};[app scheduleLocalNotification:n];}
}
- (void)timers {
    UIAlertController *a=[self alert:@"Kitchen timers" message:@"Select a timer to pause, resume or remove it."];
    [a addAction:[UIAlertAction actionWithTitle:@"New timer" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self newTimer];}]];
    for(NSMutableDictionary *t in self.model.timers){NSString *title=[NSString stringWithFormat:@"%@ · %@",t[@"name"],[t[@"done"] boolValue]?@"Done":duration([self.model remaining:t now:[NSDate date]])];[a addAction:[UIAlertAction actionWithTitle:title style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self timerDetail:t];}]];}
    [self cancel:a];[self show:a];
}
- (void)newTimer {
    UIAlertController *a=[self alert:@"New timer" message:@"Enter minutes (1–1440)."];
    [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=@"Name, e.g. Pasta";}];[a addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=@"Minutes";f.keyboardType=UIKeyboardTypeNumberPad;}];
    [a addAction:[UIAlertAction actionWithTitle:@"Start" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
        NSString *raw=a.textFields[1].text;NSScanner *scanner=[NSScanner scannerWithString:raw?:@""];NSInteger m=0;
        if(![scanner scanInteger:&m]||!scanner.isAtEnd||m<1||m>1440){[self message:@"Invalid time" text:@"Use a whole number from 1 to 1440."];return;}
        NSDictionary *t=[self.model addTimer:a.textFields[0].text.length?a.textFields[0].text:@"Timer" seconds:m*60 now:[NSDate date]];
        if(t){[self schedule:t];[self tick];}else [self message:@"Timer limit" text:@"Remove a timer before adding another."];
    }]];[self cancel:a];[self show:a];
}
- (void)timerDetail:(NSMutableDictionary *)t {
    UIAlertController *a=[self alert:t[@"name"] message:duration([self.model remaining:t now:[NSDate date]])];
    if(![t[@"done"] boolValue])[a addAction:[UIAlertAction actionWithTitle:[t[@"running"] boolValue]?@"Pause":@"Resume" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self.model toggleTimer:t now:[NSDate date]];[self schedule:t];[self tick];}]];
    [a addAction:[UIAlertAction actionWithTitle:@"Remove timer" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){t[@"running"]=@NO;[self schedule:t];[self.model removeTimer:t];[self tick];}]];[self cancel:a];[self show:a];
}
- (void)recipes {
    UIAlertController *a=[self alert:@"Recipe book" message:nil];[a addAction:[UIAlertAction actionWithTitle:@"New recipe" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self editRecipe:nil];}]];
    for(NSMutableDictionary *r in self.model.recipes)[a addAction:[UIAlertAction actionWithTitle:r[@"name"] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self recipeDetail:r];}]];[self cancel:a];[self show:a];
}
- (void)editRecipe:(NSMutableDictionary *)r {
    UIAlertController *a=[self alert:r?@"Edit recipe":@"New recipe" message:@"Separate ingredients and cooking steps with |."];
    NSArray *keys=@[@"name",@"ingredients",@"steps"],*labels=@[@"Recipe name",@"Ingredients",@"Steps"];
    for(NSUInteger i=0;i<keys.count;i++) [a addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=labels[i];f.text=r[keys[i]];}];
    [a addAction:[UIAlertAction actionWithTitle:@"Save" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){
        if(![a.textFields[0].text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]].length){[self message:@"Name required" text:@"Please enter a recipe name."];return;}
        NSMutableDictionary *item=r?:[NSMutableDictionary dictionary];for(NSUInteger i=0;i<keys.count;i++)item[keys[i]]=a.textFields[i].text?:@"";
        if(!r)[self.model.recipes addObject:item];[self.model save];[self rebuild];
    }]];[self cancel:a];[self show:a];
}
- (void)recipeDetail:(NSMutableDictionary *)r {
    NSString *s=[NSString stringWithFormat:@"Ingredients\n%@\n\nMethod\n%@",[r[@"ingredients"] stringByReplacingOccurrencesOfString:@"|" withString:@"\n"],[r[@"steps"] stringByReplacingOccurrencesOfString:@"|" withString:@"\n"]];
    UIAlertController *a=[self alert:r[@"name"] message:s];[a addAction:[UIAlertAction actionWithTitle:@"Edit" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self editRecipe:r];}]];
    [a addAction:[UIAlertAction actionWithTitle:@"Delete" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){[self.model.recipes removeObjectIdenticalTo:r];[self.model save];[self rebuild];}]];[self cancel:a];[self show:a];
}
- (void)shopping {
    UIAlertController *a=[self alert:@"Shopping list" message:@"Tap an item to check or remove it."];[a addAction:[UIAlertAction actionWithTitle:@"Add item" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self addItem];}]];
    for(NSMutableDictionary *i in self.model.shopping)[a addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"%@ %@",[i[@"done"] boolValue]?@"✓":@"○",i[@"name"]] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self item:i];}]];[self cancel:a];[self show:a];
}
- (void)addItem {UIAlertController *a=[self alert:@"Add shopping item" message:nil];[a addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=@"Item";}];[a addAction:[UIAlertAction actionWithTitle:@"Add" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){if(a.textFields[0].text.length){[self.model.shopping addObject:[@{@"name":a.textFields[0].text,@"done":@NO} mutableCopy]];[self.model save];[self rebuild];}}]];[self cancel:a];[self show:a];}
- (void)item:(NSMutableDictionary *)i {UIAlertController *a=[self alert:i[@"name"] message:nil];[a addAction:[UIAlertAction actionWithTitle:[i[@"done"] boolValue]?@"Uncheck":@"Check off" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){i[@"done"]=@(![i[@"done"] boolValue]);[self.model save];[self rebuild];}]];[a addAction:[UIAlertAction actionWithTitle:@"Delete" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *x){[self.model.shopping removeObjectIdenticalTo:i];[self.model save];[self rebuild];}]];[self cancel:a];[self show:a];}
- (void)converter {
    NSArray *names=@[@"g → oz",@"oz → g",@"ml → UK fl oz",@"UK fl oz → ml",@"°C → °F",@"°F → °C"];UIAlertController *a=[self alert:@"Kitchen converter" message:@"Select units"];
    for(NSInteger i=0;i<(NSInteger)names.count;i++)[a addAction:[UIAlertAction actionWithTitle:names[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self convert:i title:names[i]];}]];[self cancel:a];[self show:a];
}
- (void)convert:(NSInteger)mode title:(NSString *)title {UIAlertController *a=[self alert:title message:nil];[a addTextFieldWithConfigurationHandler:^(UITextField *f){f.placeholder=@"Value";f.keyboardType=UIKeyboardTypeNumbersAndPunctuation;}];[a addAction:[UIAlertAction actionWithTitle:@"Convert" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){NSScanner *s=[NSScanner scannerWithString:a.textFields[0].text?:@""];double v=0;if(![s scanDouble:&v]||!s.isAtEnd||!isfinite(v)||(mode<4&&v<0)||!isfinite(KAConvert(v,mode))){[self message:@"Invalid value" text:@"Enter a valid number."];return;}[self message:title text:[NSString stringWithFormat:@"%.3f",KAConvert(v,mode)]];}]];[self cancel:a];[self show:a];}
- (void)music {UIAlertController *a=[self alert:@"Music" message:self.player.nowPlayingItem.title?:@"Local music library"];[a addAction:[UIAlertAction actionWithTitle:@"Choose music" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self pickMusic];}]];[a addAction:[UIAlertAction actionWithTitle:@"Play / pause" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self toggleMusic];}]];[a addAction:[UIAlertAction actionWithTitle:@"Next track" style:UIAlertActionStyleDefault handler:^(UIAlertAction *x){[self nextMusic];}]];[self cancel:a];[self show:a];}
- (void)pickMusic {MPMediaPickerController *p=[[MPMediaPickerController alloc] initWithMediaTypes:MPMediaTypeMusic];p.delegate=self;p.allowsPickingMultipleItems=YES;p.showsCloudItems=NO;[self presentViewController:p animated:YES completion:nil];}
- (void)mediaPicker:(MPMediaPickerController *)p didPickMediaItems:(MPMediaItemCollection *)items {[self dismissViewControllerAnimated:YES completion:nil];[self.player setQueueWithItemCollection:items];[self.player play];[self tick];}
- (void)mediaPickerDidCancel:(MPMediaPickerController *)p {[self dismissViewControllerAnimated:YES completion:nil];}
- (void)toggleMusic {if(self.player.playbackState==MPMusicPlaybackStatePlaying)[self.player pause];else [self.player play];[self tick];}
- (void)nextMusic {[self.player skipToNextItem];[self tick];}
@end
@interface KitchenDelegate : UIResponder <UIApplicationDelegate>
@property(nonatomic,strong) UIWindow *window;
@end
@implementation KitchenDelegate
- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options {
    [app registerUserNotificationSettings:[UIUserNotificationSettings settingsForTypes:UIUserNotificationTypeAlert|UIUserNotificationTypeSound categories:nil]];
    app.idleTimerDisabled=YES;self.window=[[UIWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];self.window.rootViewController=[KitchenVC new];[self.window makeKeyAndVisible];return YES;
}
@end
int main(int argc,char **argv){@autoreleasepool{return UIApplicationMain(argc,argv,nil,NSStringFromClass([KitchenDelegate class]));}}
