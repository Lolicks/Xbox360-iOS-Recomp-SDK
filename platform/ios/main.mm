#import <UIKit/UIKit.h>
#import <MetalKit/MetalKit.h>
#include "audio/Tone.hpp"
#include "input/Controller.hpp"

extern "C" int guest_demo();

@interface Demo : UIViewController<MTKViewDelegate>
@end

@implementation Demo {
    MTKView *_surface;
    id<MTLCommandQueue> _queue;
    id<MTLRenderPipelineState> _pipeline;
    Tone _tone;
    Controller _pad;
    BOOL _alternate, _submitted;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    const int value = guest_demo();
    NSLog(@"PPC result %d", value);
    if (value != 42) [NSException raise:@"GuestFailure" format:@"Expected 42, got %d", value];
    id<MTLDevice> device = MTLCreateSystemDefaultDevice();
    _queue = [device newCommandQueue];
    id<MTLLibrary> library = [device newDefaultLibrary];
    MTLRenderPipelineDescriptor *desc = [MTLRenderPipelineDescriptor new];
    desc.vertexFunction = [library newFunctionWithName:@"sdk_vert"];
    desc.fragmentFunction = [library newFunctionWithName:@"sdk_frag"];
    desc.colorAttachments[0].pixelFormat = MTLPixelFormatBGRA8Unorm;
    NSError *error = nil;
    if (_queue && desc.vertexFunction && desc.fragmentFunction)
        _pipeline = [device newRenderPipelineStateWithDescriptor:desc error:&error];
    if (!_pipeline) [NSException raise:@"MetalFailure" format:@"Device %@, library %@, error %@",device,library,error];
    _surface = [[MTKView alloc] initWithFrame:self.view.bounds device:device];
    _surface.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _surface.framebufferOnly = NO; // Enable first-frame readback.
    _surface.preferredFramesPerSecond = 30;
    _surface.delegate = self;
    [_surface addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(toggle)]];
    [self.view addSubview:_surface];
}
- (void)toggle {
    _alternate = !_alternate;
    OSStatus status = _tone.play();
    if (status) NSLog(@"AudioQueue error %d", (int)status);
}
- (void)suspend:(BOOL)paused {
    _surface.paused = paused;
    if (paused) _tone.stop();
}
- (void)mtkView:(MTKView *)view drawableSizeWillChange:(CGSize)size {}
- (void)drawInMTKView:(MTKView *)view {
    if (_pad.pressed()) [self toggle];
    view.clearColor = MTLClearColorMake(_alternate ? 0.21 : 0.02,0.03,0.06,1);
    MTLRenderPassDescriptor *pass = view.currentRenderPassDescriptor;
    id<CAMetalDrawable> frame = view.currentDrawable;
    if (!pass || !frame) return;
    id<MTLCommandBuffer> cmd = [_queue commandBuffer];
    id<MTLRenderCommandEncoder> enc = [cmd renderCommandEncoderWithDescriptor:pass];
    [enc setRenderPipelineState:_pipeline];
    [enc drawPrimitives:MTLPrimitiveTypeTriangle vertexStart:0 vertexCount:3];
    [enc endEncoding];
    if (!_submitted) {
        id<MTLTexture> tex = frame.texture;
        id<MTLBuffer> pixel = [view.device newBufferWithLength:256 options:MTLResourceStorageModeShared];
        if (!pixel) [NSException raise:@"MetalFailure" format:@"Cannot allocate readback"];
        id<MTLBlitCommandEncoder> copy = [cmd blitCommandEncoder];
        [copy copyFromTexture:tex sourceSlice:0 sourceLevel:0
                 sourceOrigin:MTLOriginMake(tex.width/2,tex.height/2,0)
                   sourceSize:MTLSizeMake(1,1,1) toBuffer:pixel destinationOffset:0
       destinationBytesPerRow:256 destinationBytesPerImage:256];
        [copy endEncoding];
        [cmd addCompletedHandler:^(id<MTLCommandBuffer> done) {
            const auto *bgra = static_cast<const uint8_t *>(pixel.contents);
            BOOL ok = done.status == MTLCommandBufferStatusCompleted &&
                      bgra[0] > 100 && bgra[1] > 100 && bgra[2] > 40 && bgra[3] == 255;
            NSString *report = [NSString stringWithFormat:@"PPC=42 Metal=%@ error=%@",
                                ok ? @"PASS" : @"FAIL", done.error];
            NSLog(@"%@",report);
            NSURL *dir = [NSFileManager.defaultManager URLsForDirectory:NSCachesDirectory
                                                              inDomains:NSUserDomainMask].firstObject;
            NSError *io = nil;
            if (![report writeToURL:[dir URLByAppendingPathComponent:@"diagnostics.txt"]
                         atomically:YES encoding:NSUTF8StringEncoding error:&io]) NSLog(@"%@",io);
        }];
        _submitted = YES;
    }
    [cmd presentDrawable:frame];
    [cmd commit];
}
@end

@interface Scene : UIResponder<UIWindowSceneDelegate>
@property(strong,nonatomic) UIWindow *window;
@end
@implementation Scene
- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session
      options:(UISceneConnectionOptions *)options {
    self.window = [[UIWindow alloc] initWithWindowScene:(UIWindowScene *)scene];
    self.window.rootViewController = [Demo new];
    [self.window makeKeyAndVisible];
}
- (void)sceneWillResignActive:(UIScene *)scene { [(Demo *)self.window.rootViewController suspend:YES]; }
- (void)sceneDidBecomeActive:(UIScene *)scene { [(Demo *)self.window.rootViewController suspend:NO]; }
@end

@interface App : UIResponder<UIApplicationDelegate>
@end
@implementation App
- (UISceneConfiguration *)application:(UIApplication *)application
 configurationForConnectingSceneSession:(UISceneSession *)session options:(UISceneConnectionOptions *)options {
    UISceneConfiguration *config = [[UISceneConfiguration alloc] initWithName:nil sessionRole:session.role];
    config.delegateClass = Scene.class;
    return config;
}
@end

int main(int argc, char **argv) {
    @autoreleasepool { return UIApplicationMain(argc, argv, nil, NSStringFromClass(App.class)); }
}
