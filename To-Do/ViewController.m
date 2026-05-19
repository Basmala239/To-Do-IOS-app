//
//  ViewController.m
//  todo
//
//  Created by بسمله ابوزيد احمد on 27/04/2026.
//

#import "ViewController.h"
#import "TaskTableViewCell.h"
#import "AddTaskViewController.h"
#import "AppDelegate.h"
#import "Task+CoreDataClass.h"
#import "Task+CoreDataProperties.h"

@interface ViewController () <UITableViewDelegate, UITableViewDataSource, UISearchBarDelegate>

@property IBOutlet UITableView *tableView;
@property IBOutlet UISegmentedControl *segment;
@property IBOutlet UISearchBar *search;
@property IBOutlet UIImageView *noTasks;

@property NSMutableArray<Task *> *allTasks;
@property NSMutableArray<Task *> *filteredTasks;
@property (nonatomic, strong) NSManagedObjectContext *context;
@property NSMutableDictionary<NSString *, NSMutableArray<Task *> *> *groupedTasks;
@property NSArray<NSString *> *sectionTitles;
@property BOOL bypri;

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    _bypri = NO;
    
    
    AppDelegate *appDelegate = (AppDelegate *)[UIApplication sharedApplication].delegate;
    self.context = appDelegate.persistentContainer.viewContext;
    
    
    _allTasks = [NSMutableArray array];
    _filteredTasks = [NSMutableArray array];
    _sectionTitles = @[@"High", @"Medium", @"Low"];
    _groupedTasks = [NSMutableDictionary dictionary];
    for (NSString *title in _sectionTitles) {
        _groupedTasks[title] = [NSMutableArray array];
    }
    
    _tableView.dataSource = self;
    _tableView.delegate = self;
    _search.delegate = self;
    
    [_segment addTarget:self action:@selector(filterTasks) forControlEvents:UIControlEventValueChanged];
    
    [self loadTasksFromCoreData];
    
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(loadTasksFromCoreData)
                                                 name:@"TaskSaved"
                                               object:nil];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)loadTasksFromCoreData {
    NSFetchRequest<Task *> *request = [Task fetchRequest];
    NSSortDescriptor *sort = [NSSortDescriptor sortDescriptorWithKey:@"creationDate" ascending:NO];
    request.sortDescriptors = @[sort];
    
    NSError *error = nil;
    NSArray<Task *> *tasks = [self.context executeFetchRequest:request error:&error];
    
    if (error) {
        NSLog(@"Fetch error: %@", error);
    } else {
        self.allTasks = [NSMutableArray arrayWithArray:tasks];
        [self filterTasks];
    }
}

- (void)filterTasks {
    [_filteredTasks removeAllObjects];
    
    for (NSString *key in _sectionTitles) {
        [_groupedTasks[key] removeAllObjects];
    }
    
    NSInteger index = self.segment.selectedSegmentIndex;
    _bypri = (index == 4);
    
    if (index == 0) {
        _filteredTasks = [NSMutableArray arrayWithArray:_allTasks];
    } else if (_bypri) {
        for (Task *task in _allTasks) {
            if ([_sectionTitles containsObject:task.priority]) {
                [_groupedTasks[task.priority] addObject:task];
            }
        }
    } else {
        NSString *filterValue = @[@"", @"To-Do", @"In Progress", @"Completed", @""][index];
        for (Task *task in _allTasks) {
            if ([task.status isEqualToString:filterValue]) {
                [_filteredTasks addObject:task];
            }
        }
    }
    [self.tableView reloadData];
}
-(IBAction) addTask:(id)sender{
    AddTaskViewController *addTask = [self.storyboard instantiateViewControllerWithIdentifier:@"addTask"];
    [addTask setModalTransitionStyle: UIModalTransitionStyleCrossDissolve];
    
    [self.navigationController pushViewController:addTask animated:YES];
}
#pragma mark - TableView Data Source

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    return _bypri ? _sectionTitles.count : 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return _bypri ? _sectionTitles[section] : nil;
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    NSInteger count = 0;
    if (_bypri) {
        count = [_groupedTasks[_sectionTitles[section]] count];
    } else {
        count = _filteredTasks.count;
    }
    
    _noTasks.hidden = (count > 0);
    return count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    TaskTableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:@"cell" forIndexPath:indexPath];
    Task *task;
    
    if (_bypri) {
        task = _groupedTasks[_sectionTitles[indexPath.section]][indexPath.row];
    } else {
        task = _filteredTasks[indexPath.row];
    }
    cell.cellView.layer.cornerRadius =12.0;
    cell.priorityColor.layer.cornerRadius = 12.0;
    cell.titleLabel.text = task.name;
    cell.descriptionLabel.text = task.taskDescription;
    cell.statusLabel.text = task.status;
    cell.priorityIndicator.image = [UIImage imageNamed:task.priority];
    
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    [formatter setDateFormat:@"yyyy-MM-dd HH:mm"];
    cell.dateLabel.text = [formatter stringFromDate:task.reminderDate];
    
    if ([task.priority isEqualToString:@"High"]) {
        cell.priorityColor.backgroundColor = [UIColor redColor];
    } else if ([task.priority isEqualToString:@"Medium"]) {
        cell.priorityColor.backgroundColor = [UIColor orangeColor];
    } else {
        cell.priorityColor.backgroundColor = [UIColor greenColor];
    }
    
    return cell;
}
- (UISwipeActionsConfiguration *)tableView:(UITableView *)tableView trailingSwipeActionsConfigurationForRowAtIndexPath:(NSIndexPath *)indexPath {
    
    UIContextualAction *deleteAction = [UIContextualAction contextualActionWithStyle:UIContextualActionStyleDestructive
                                                                               title:@"Delete"
                                                                             handler:^(UIContextualAction * _Nonnull action, __kindof UIView * _Nonnull sourceView, void (^ _Nonnull completionHandler)(BOOL)) {
        
        
        UIAlertController *confirmAlert = [UIAlertController alertControllerWithTitle:@"Delete Task"
                                                                              message:@"Are you sure you want to delete this task? This action cannot be undone."
                                                                       preferredStyle:UIAlertControllerStyleAlert];
        
        UIAlertAction *yesAction = [UIAlertAction actionWithTitle:@"Delete" style:UIAlertActionStyleDestructive handler:^(UIAlertAction * _Nonnull action) {
            
            
            Task *taskToDelete = self.filteredTasks[indexPath.row];
            [self.context deleteObject:taskToDelete];
            
            NSError *error = nil;
            if ([self.context save:&error]) {
                
                [self loadTasksFromCoreData];
                [self showAlertWithTitle:@"Success" message:@"Task deleted successfully." isSuccess:YES];
                completionHandler(YES);
            } else {
                NSLog(@"Error: %@", error);
                [self showAlertWithTitle:@"Error" message:@"Failed to delete the task." isSuccess:NO];
                completionHandler(NO);
            }
        }];
        
        UIAlertAction *cancelAction = [UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:^(UIAlertAction * _Nonnull action) {
            completionHandler(NO);
        }];
        
        [confirmAlert addAction:yesAction];
        [confirmAlert addAction:cancelAction];
        
        [self presentViewController:confirmAlert animated:YES completion:nil];
    }];
    
    return [UISwipeActionsConfiguration configurationWithActions:@[deleteAction]];
}
- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    
    Task *selectedTask = self.filteredTasks[indexPath.row];
    
    AddTaskViewController *detailsVC = [self.storyboard instantiateViewControllerWithIdentifier:@"addTask"];
    [detailsVC setModalTransitionStyle: UIModalTransitionStyleCrossDissolve];
    detailsVC.task = selectedTask;
    [self.navigationController pushViewController:detailsVC animated:YES];
}
#pragma mark - Search
- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText{
    NSString *input = [searchText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    
    [self filterTasks];
    if(input.length != 0){
        NSMutableArray * searchedTasks = [NSMutableArray array];
        for (Task * task in _filteredTasks) {
            NSRange range = [task.name rangeOfString: input options: NSCaseInsensitiveSearch];
            
            if(range.location !=  NSNotFound){
                [searchedTasks addObject: task];
            }
        }
        _filteredTasks = searchedTasks;
    }
    [_tableView reloadData];
    
}


#pragma mark - alert
- (void)showAlertWithTitle:(NSString *)title message:(NSString *)message isSuccess:(BOOL)isSuccess {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    
    UIAlertAction *action = [UIAlertAction actionWithTitle:(isSuccess ? @"Great!" : @"Try Again")
                                                     style:UIAlertActionStyleDefault
                                                   handler:nil];
    
    [alert addAction:action];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
