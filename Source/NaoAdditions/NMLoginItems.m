//
//  NMLoginItems.m
//
//  Some code copyright 2009 Naotaka Morimoto.
//
//	Much of this code was taken and adapted from GTMLoginItems of Google
//	Toolbox for Mac and QSBPreferenceWindowController of Quick Search Box 
//	for the Mac by Google Inc.
//	This code is also released under Apache License, Version 2.0.
//

//
//  Copyright (c) 2008-2009 Google Inc. All rights reserved.
//
//  Redistribution and use in source and binary forms, with or without
//  modification, are permitted provided that the following conditions are
//  met:
//
//    * Redistributions of source code must retain the above copyright
//  notice, this list of conditions and the following disclaimer.
//    * Redistributions in binary form must reproduce the above
//  copyright notice, this list of conditions and the following disclaimer
//  in the documentation and/or other materials provided with the
//  distribution.
//    * Neither the name of Google Inc. nor the names of its
//  contributors may be used to endorse or promote products derived from
//  this software without specific prior written permission.
//
//  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS
//  "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT
//  LIMITED TO, THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR
//  A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT
//  OWNER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL,
//  SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
//  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE,
//  DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY
//  THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
//  (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
//  OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//

#import "NMLoginItems.h"

#import <ServiceManagement/ServiceManagement.h>

/* 
 LSSharedFileList login items no longer work, and SMAppService can only register
 the running app itself, so any other path is ignored.
 */
static SMAppService *serviceForPath(NSString *path)
{
	if (![path isEqualToString:[[NSBundle mainBundle] bundlePath]]) {
		return nil;
	}
	return [SMAppService mainAppService];
}

@implementation NMLoginItems

+ (BOOL)pathInLoginItems:(NSString *)path
{
	return [serviceForPath(path) status] == SMAppServiceStatusEnabled;
}

+ (void)addPathToLoginItems:(NSString *)path hide:(BOOL)hide
{	
	SMAppService *service = serviceForPath(path);
	if (service == nil || [service status] == SMAppServiceStatusEnabled) {
		return;
	}
	
	NSError *error = nil;
	if (![service registerAndReturnError:&error]) {
		NSLog(@"Unable to add %@ to open at login (%@)", path, error);
	}
}

+ (void)removePathFromLoginItems:(NSString *)path
{
	SMAppService *service = serviceForPath(path);
	if ([service status] != SMAppServiceStatusEnabled) {
		return;
	}
	
	NSError *error = nil;
	if (![service unregisterAndReturnError:&error]) {
		NSLog(@"Unable to remove %@ from open at login (%@)", path, error);
	}
}

@end
