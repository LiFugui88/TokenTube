#import <Cocoa/Cocoa.h>
#import <AVFoundation/AVFoundation.h>
@interface TVDesktop : NSObject <NSApplicationDelegate>
@end
@implementation TVDesktop {
    NSStatusItem *_status;
    NSMutableArray<NSWindow *> *_windows;
    NSMutableArray<AVPlayerLooper *> *_loops;
    NSMutableArray<AVQueuePlayer *> *_players;
    BOOL paused, sleeping, locked;
}
- (void)applicationDidFinishLaunching:(NSNotification *)n {
    _status = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    _status.button.image = [NSImage imageWithSystemSymbolName:@"tv"
                                     accessibilityDescription:@"老电视动态桌面"];
    _status.button.toolTip = @"TokenTube 动态桌面";
    NSMenu *menu = [NSMenu new];
    [menu addItemWithTitle:@"暂停动态桌面" action:@selector(toggle:) keyEquivalent:@""].target = self;
    [menu addItem:NSMenuItem.separatorItem];
    [menu addItemWithTitle:@"退出动态桌面" action:@selector(terminate:) keyEquivalent:@"q"].target = NSApp;
    _status.menu = menu;
    [NSNotificationCenter.defaultCenter addObserver:self
                                           selector:@selector(change:)
                                               name:NSApplicationDidChangeScreenParametersNotification
                                             object:nil];
    NSNotificationCenter *ws = NSWorkspace.sharedWorkspace.notificationCenter;
    [ws addObserver:self selector:@selector(sleep:) name:NSWorkspaceScreensDidSleepNotification object:nil];
    [ws addObserver:self selector:@selector(wake:) name:NSWorkspaceScreensDidWakeNotification object:nil];
    for (NSString *key in @[ @"com.apple.screenIsLocked", @"com.apple.screenIsUnlocked" ])
        [NSDistributedNotificationCenter.defaultCenter addObserver:self
                                                          selector:@selector(lock:)
                                                              name:key
                                                            object:nil];
    [self reload];
}
- (void)change:(NSNotification *)n {
    [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(reload) object:nil];
    [self performSelector:@selector(reload) withObject:nil afterDelay:.5];
}
- (void)sleep:(NSNotification *)n {
    sleeping = YES;
    [self sync];
}
- (void)wake:(NSNotification *)n {
    sleeping = NO;
    [self sync];
}
- (void)lock:(NSNotification *)n {
    locked = [n.name hasSuffix:@"IsLocked"];
    [self sync];
}
- (void)toggle:(NSMenuItem *)i {
    paused = !paused;
    i.title = paused ? @"继续动态桌面" : @"暂停动态桌面";
    [self sync];
}
- (void)sync {
    for (AVQueuePlayer *p in _players)
        if (paused || sleeping || locked)
            [p pause];
        else
            [p play];
}
- (void)reload {
    for (NSWindow *w in _windows)
        [w orderOut:nil];
    for (AVQueuePlayer *p in _players)
        [p pause];
    _windows = [NSMutableArray new];
    _players = [NSMutableArray new];
    _loops = [NSMutableArray new];
    for (NSScreen *s in NSScreen.screens) {
        NSRect rect = s.frame;
        BOOL internal = CGDisplayIsBuiltin([s.deviceDescription[@"NSScreenNumber"] unsignedIntValue]);
        NSURL *url = [NSBundle.mainBundle URLForResource:internal ? @"3456" : @"2560" withExtension:@"mov"];
        if (!url)
            continue;
        NSWindow *w = [[NSWindow alloc] initWithContentRect:rect
                                                  styleMask:NSWindowStyleMaskBorderless
                                                    backing:NSBackingStoreBuffered
                                                      defer:NO];
        w.releasedWhenClosed = NO;
        w.opaque = NO;
        w.backgroundColor = NSColor.clearColor;
        w.hasShadow = NO;
        w.ignoresMouseEvents = YES;
        w.level = CGWindowLevelForKey(kCGDesktopWindowLevelKey) + 1;
        w.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces |
                               NSWindowCollectionBehaviorStationary | NSWindowCollectionBehaviorIgnoresCycle;
        w.animationBehavior = NSWindowAnimationBehaviorNone;
        [w setFrame:rect display:NO];
        AVQueuePlayer *player = [AVQueuePlayer new];
        player.muted = YES;
        player.preventsDisplaySleepDuringVideoPlayback = NO;
        AVPlayerLooper *loop = [AVPlayerLooper playerLooperWithPlayer:player
                                                         templateItem:[AVPlayerItem playerItemWithURL:url]];
        AVPlayerLayer *layer = [AVPlayerLayer playerLayerWithPlayer:player];
        layer.videoGravity = AVLayerVideoGravityResizeAspect;
        w.contentView.layer = layer;
        w.contentView.wantsLayer = YES;
        [_players addObject:player];
        [_loops addObject:loop];
        [_windows addObject:w];

        for (NSNumber *delay in @[ @1, @4, @15 ])
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, delay.intValue * NSEC_PER_SEC),
                           dispatch_get_main_queue(), ^{
                             if (![self->_windows containsObject:w])
                                 return;
                             if (layer.readyForDisplay && loop.status == AVPlayerLooperStatusReady) {
                                 if (!w.isVisible)
                                     [w orderFrontRegardless];
                             } else
                                 [w orderOut:nil];
                             if (loop.error)
                                 NSLog(@"TokenTube playback failed: %@", loop.error);
                           });
    }
    [self sync];
}
@end
int main() {
    @autoreleasepool {
        NSApplication *app = NSApplication.sharedApplication;
        TVDesktop *delegate = [TVDesktop new];
        app.delegate = delegate;
        [app run];
        return 0;
    }
}
