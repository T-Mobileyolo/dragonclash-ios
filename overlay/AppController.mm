#import "AppController.h"
#import "cocos2d.h"
#import "AppDelegate.h"
#import "RootViewController.h"
#import "SDKWrapper.h"
#import "platform/ios/CCEAGLView-ios.h"
#import <AudioToolbox/AudioToolbox.h>
#import "cocos/scripting/js-bindings/jswrapper/SeApi.h"

using namespace cocos2d;

@implementation AppController

Application* app = nullptr;
@synthesize window;

#pragma mark - Application lifecycle

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    [[SDKWrapper getInstance] application:application didFinishLaunchingWithOptions:launchOptions];
    float scale = [[UIScreen mainScreen] scale];
    CGRect bounds = [[UIScreen mainScreen] bounds];
    window = [[UIWindow alloc] initWithFrame: bounds];
    app = new AppDelegate(bounds.size.width * scale, bounds.size.height * scale);
    app->setMultitouch(true);
    _viewController = [[RootViewController alloc]init];
#ifdef NSFoundationVersionNumber_iOS_7_0
    _viewController.automaticallyAdjustsScrollViewInsets = NO;
    _viewController.extendedLayoutIncludesOpaqueBars = NO;
    _viewController.edgesForExtendedLayout = UIRectEdgeAll;
#else
    _viewController.wantsFullScreenLayout = YES;
#endif
    if ( [[UIDevice currentDevice].systemVersion floatValue] < 6.0)
    {
        [window addSubview: _viewController.view];
    }
    else
    {
        [window setRootViewController:_viewController];
    }
    [window makeKeyAndVisible];
    [[UIApplication sharedApplication] setStatusBarHidden:YES];
    app->start();
    return YES;
}

- (void)applicationWillResignActive:(UIApplication *)application {
    app->onPause();
    [[SDKWrapper getInstance] applicationWillResignActive:application];
}

- (void)applicationDidBecomeActive:(UIApplication *)application {
    app->onResume();
    [[SDKWrapper getInstance] applicationDidBecomeActive:application];
}

- (void)applicationDidEnterBackground:(UIApplication *)application {
    [[SDKWrapper getInstance] applicationDidEnterBackground:application];
}

- (void)applicationWillEnterForeground:(UIApplication *)application {
    [[SDKWrapper getInstance] applicationWillEnterForeground:application];
}

- (void)applicationWillTerminate:(UIApplication *)application
{
    [[SDKWrapper getInstance] applicationWillTerminate:application];
    delete app;
    app = nil;
}

- (void)applicationDidReceiveMemoryWarning:(UIApplication *)application {
}

#pragma mark - Native Bridge for game JS (jsb.reflection.callStaticMethod -> "AppController")

+ (void)dl_evalJS:(NSString *)script {
    if (!script.length) return;
    auto run = ^{
        auto se = se::ScriptEngine::getInstance();
        if (se) se->evalString([script UTF8String]);
    };
    if ([NSThread isMainThread]) {
        run();
    } else {
        dispatch_async(dispatch_get_main_queue(), run);
    }
}

+ (NSString *)gainIOSBMSVersion {
    return @"2.0.0";
}

+ (NSString *)gaiIOSProductList {
    return @"[]";
}

+ (void)showBannerAds1 {
}

+ (void)hiddenBanner {
}

+ (void)showTestAD {
    [self showAds];
}

// 激励视频免广告：直接按完整看完回调发奖
+ (void)showAds {
    [self dl_evalJS:@"window.iOSSendMsg && window.iOSSendMsg('playAds')"];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.12 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [AppController dl_evalJS:@"window.iOSSendMsg && window.iOSSendMsg('rewardPlayEnd')"];
        [AppController dl_evalJS:@"window.iOSSendMsg && window.iOSSendMsg('playAdsEnd')"];
    });
}

+ (void)fullscreenAds {
    [self dl_evalJS:@"window.iOSSendMsg && window.iOSSendMsg('playAdsEnd')"];
}

+ (void)ddd2 {
    AudioServicesPlaySystemSound(1519);
}

+ (void)ddd3 {
    AudioServicesPlaySystemSound(1520);
}

+ (void)iOSBuy:(NSString *)goodsId {
    [self dl_evalJS:@"window.iOSBuySendMsg && window.iOSBuySendMsg('0')"];
}

+ (void)toBuyRestore {
}

+ (void)toShareFaceBook {
}

+ (void)checkPurchasesInApp {
}

@end
