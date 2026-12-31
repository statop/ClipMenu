#import "Sparkle.h"

@implementation SUUpdater

+ (SUUpdater *)sharedUpdater
{
	static SUUpdater *shared = nil;
	if (shared == nil) {
		shared = [[SUUpdater alloc] init];
	}
	return shared;
}

- (NSDate *)lastUpdateCheckDate { return nil; }
- (void)setFeedURL:(NSURL *)url {}
- (void)setAutomaticallyChecksForUpdates:(BOOL)flag {}
- (void)setUpdateCheckInterval:(NSTimeInterval)interval {}
- (IBAction)checkForUpdates:(id)sender {}

@end
