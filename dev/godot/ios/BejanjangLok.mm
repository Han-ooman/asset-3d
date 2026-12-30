// Jembatan Bejanjang Lok untuk SambasKu iOS. Dibangun jadi BejanjangLok.framework
// oleh build.sh dan baru dimuat saat game dibuka.
//
// Godot tidak aman dimatikan lalu dinyalakan lagi dalam satu proses. Jadi mesin
// dinyalakan sekali; keluar = jeda + sembunyikan, buka lagi = lanjutkan.
#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>

// Bagian Godot 4.8 yang dipakai (drivers/apple_embedded).
int apple_embedded_main(int argc, char **argv);
void godot_apple_embedded_plugins_initialize() {}
void godot_apple_embedded_plugins_deinitialize() {}

@interface GDTViewController : UIViewController
@end

@interface GDTAppDelegateService : NSObject
@property(class, weak, nonatomic) GDTViewController *viewController;
- (void)applicationDidBecomeActive:(UIApplication *)application;
- (void)applicationWillResignActive:(UIApplication *)application;
- (void)applicationDidEnterBackground:(UIApplication *)application;
- (void)applicationWillEnterForeground:(UIApplication *)application;
@end

/// Diisi main.gd saat tombol keluar ditekan.
static const char *kExitFlag = "BEJANJANG_LOK_KELUAR";
/// Argumen tiap kali game dibuka, satu per baris. Dibaca `OPEN_ARGS` di boot.gd.
static const char *kOpenArgs = "BEJANJANG_LOK_BUKA";

__attribute__((visibility("default")))
@interface BejanjangLok : NSObject
@end

@implementation BejanjangLok {
	GDTAppDelegateService *_service;
	GDTViewController *_controller;
	UIWindow *_window;
	__weak UIWindow *_host;
	NSTimer *_exitTimer;
	BOOL _failed;
	AVAudioSessionCategory _hostCategory;
	AVAudioSessionCategoryOptions _hostOptions;
}

+ (instancetype)shared {
	static BejanjangLok *shared;
	static dispatch_once_t once;
	dispatch_once(&once, ^{
		shared = [BejanjangLok new];
	});
	return shared;
}

/// @{ id: id paket, pack: paket peta, api: host API, relay: host relay, ticket: tiket, scene: UIWindowScene }.
/// Kunci `city` masih dibaca selama migrasi.
/// NO = mesin gagal menyala. Semua nilai berlaku lagi setiap game dibuka.
- (NSNumber *)open:(NSDictionary *)options {
	if (_window && !_window.hidden) {
		return @YES;
	}
	NSMutableArray<NSString *> *args = [NSMutableArray array];
	NSString *packId = options[@"id"] ?: options[@"city"] ?: @"";
	[args addObject:[NSString stringWithFormat:@"--id=%@", packId]];
	for (NSString *key in @[ @"pack", @"api", @"relay", @"ticket" ]) {
		[args addObject:[NSString stringWithFormat:@"--%@=%@", key, options[key] ?: @""]];
	}
	setenv(kOpenArgs, [args componentsJoinedByString:@"\n"].UTF8String, 1);
	if (!_controller && ![self startEngine]) {
		return @NO;
	}
	UIWindowScene *scene = options[@"scene"];
	_host = scene.keyWindow;

	AVAudioSession *audio = AVAudioSession.sharedInstance;
	_hostCategory = audio.category;
	_hostOptions = audio.categoryOptions;
	[audio setCategory:AVAudioSessionCategoryAmbient error:nil];

	// Jendela sendiri: di jendela Flutter, Godot menimpa aturan orientasi
	// milik root view controller (propagateUIPreferencesToRootViewController).
	_window = [[UIWindow alloc] initWithWindowScene:scene];
	_window.rootViewController = _controller;
	[_window makeKeyAndVisible];
	[self rotate:UIInterfaceOrientationMaskLandscape];

	unsetenv(kExitFlag);
	[_service applicationDidBecomeActive:UIApplication.sharedApplication];
	__weak BejanjangLok *weakSelf = self;
	_exitTimer = [NSTimer scheduledTimerWithTimeInterval:0.1 repeats:YES block:^(NSTimer *timer) {
		if (getenv(kExitFlag)) {
			[weakSelf close];
		}
	}];
	return @YES;
}

- (void)close {
	[_exitTimer invalidate];
	_exitTimer = nil;
	unsetenv(kExitFlag);
	[_service applicationWillResignActive:UIApplication.sharedApplication];
	_window.hidden = YES;
	_window.rootViewController = nil;
	_window = nil;
	[_host makeKeyAndVisible];
	if (@available(iOS 16.0, *)) {
		[_host.rootViewController setNeedsUpdateOfSupportedInterfaceOrientations];
	}
	[self rotate:UIInterfaceOrientationMaskPortrait];
	[AVAudioSession.sharedInstance setCategory:_hostCategory withOptions:_hostOptions error:nil];
}

- (void)rotate:(UIInterfaceOrientationMask)mask {
	UIWindowScene *scene = _window.windowScene ?: _host.windowScene;
	if (@available(iOS 16.0, *)) {
		[scene requestGeometryUpdateWithPreferences:[[UIWindowSceneGeometryPreferencesIOS alloc] initWithInterfaceOrientations:mask]
									   errorHandler:^(NSError *error) {
										   NSLog(@"Bejanjang Lok: orientasi ditolak: %@", error);
									   }];
	} else {
		[UIViewController attemptRotationToDeviceOrientation];
	}
}

- (BOOL)startEngine {
	// Setelah gagal, Godot membersihkan data kelasnya; menyalakannya lagi = crash.
	if (_failed) {
		return NO;
	}
	// Template iOS resmi menolak --main-pack. Godot mencari Runner.pck (nama
	// program) di folder `godot_path` pada Info.plist, yaitu framework ini.
	// Godot menyimpan pointer argumen, jadi sengaja tidak dibebaskan.
	static char *argv[1];
	argv[0] = strdup(NSBundle.mainBundle.executablePath.UTF8String);
	if (apple_embedded_main(1, argv) != 0) {
		_failed = YES;
		return NO;
	}
	_service = [GDTAppDelegateService new];
	_controller = [GDTViewController new];
	GDTAppDelegateService.viewController = _controller;

	NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
	[center addObserver:self selector:@selector(onActive) name:UIApplicationDidBecomeActiveNotification object:nil];
	[center addObserver:self selector:@selector(onInactive) name:UIApplicationWillResignActiveNotification object:nil];
	[center addObserver:self selector:@selector(onBackground) name:UIApplicationDidEnterBackgroundNotification object:nil];
	[center addObserver:self selector:@selector(onForeground) name:UIApplicationWillEnterForegroundNotification object:nil];
	return YES;
}

// Status aplikasi diteruskan hanya selama game tampil.
- (void)onActive {
	if (_window) [_service applicationDidBecomeActive:UIApplication.sharedApplication];
}

- (void)onInactive {
	if (_window) [_service applicationWillResignActive:UIApplication.sharedApplication];
}

- (void)onBackground {
	if (_window) [_service applicationDidEnterBackground:UIApplication.sharedApplication];
}

- (void)onForeground {
	if (_window) [_service applicationWillEnterForeground:UIApplication.sharedApplication];
}

@end
