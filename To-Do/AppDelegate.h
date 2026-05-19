//
//  AppDelegate.h
//  To-Do
//
//  Created by بسمله ابوزيد احمد on 27/04/2026.
//

#import <UIKit/UIKit.h>
#import <CoreData/CoreData.h>

@interface AppDelegate : UIResponder <UIApplicationDelegate>

@property (readonly, strong) NSPersistentContainer *persistentContainer;

- (void)saveContext;


@end

