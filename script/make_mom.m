//
//  Writes Snippets.mom, the compiled form of Snippets.xcdatamodel, without needing Xcode's momc.
//  Keep in step with Snippets.xcdatamodel.
//

#import <CoreData/CoreData.h>

static NSAttributeDescription *attribute(NSString *name, NSAttributeType type, BOOL optional, id defaultValue)
{
	NSAttributeDescription *a = [[NSAttributeDescription alloc] init];
	a.name = name;
	a.attributeType = type;
	a.optional = optional;
	a.defaultValue = defaultValue;
	return a;
}

int main(int argc, const char *argv[])
{
	@autoreleasepool {
		if (argc != 2) return 2;

		NSEntityDescription *folder = [[NSEntityDescription alloc] init];
		NSEntityDescription *snippet = [[NSEntityDescription alloc] init];
		folder.name = @"Folder";
		snippet.name = @"Snippet";

		NSRelationshipDescription *toSnippets = [[NSRelationshipDescription alloc] init];
		toSnippets.name = @"snippets";
		toSnippets.destinationEntity = snippet;
		toSnippets.minCount = 0;
		toSnippets.maxCount = 0;
		toSnippets.deleteRule = NSCascadeDeleteRule;
		toSnippets.optional = YES;

		NSRelationshipDescription *toFolder = [[NSRelationshipDescription alloc] init];
		toFolder.name = @"folder";
		toFolder.destinationEntity = folder;
		toFolder.minCount = 1;
		toFolder.maxCount = 1;
		toFolder.deleteRule = NSNullifyDeleteRule;
		toFolder.optional = YES;

		toSnippets.inverseRelationship = toFolder;
		toFolder.inverseRelationship = toSnippets;

		folder.properties = @[
			attribute(@"title", NSStringAttributeType, NO, @"untitled folder"),
			attribute(@"enabled", NSBooleanAttributeType, YES, @YES),
			attribute(@"index", NSInteger16AttributeType, NO, nil),
			toSnippets];
		snippet.properties = @[
			attribute(@"content", NSStringAttributeType, YES, nil),
			attribute(@"title", NSStringAttributeType, NO, @"untitled snippet"),
			attribute(@"enabled", NSBooleanAttributeType, YES, @YES),
			attribute(@"index", NSInteger16AttributeType, NO, nil),
			toFolder];

		NSManagedObjectModel *model = [[NSManagedObjectModel alloc] init];
		model.entities = @[folder, snippet];

		NSError *error = nil;
		NSData *data = [NSKeyedArchiver archivedDataWithRootObject:model requiringSecureCoding:NO error:&error];
		if (![data writeToFile:@(argv[1]) options:NSDataWritingAtomic error:&error]) {
			NSLog(@"make_mom: %@", error);
			return 1;
		}
	}
	return 0;
}
