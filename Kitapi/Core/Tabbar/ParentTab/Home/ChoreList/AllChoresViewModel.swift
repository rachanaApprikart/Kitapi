//
//  AllChoresViewModel.swift
//  Kitapi
//
//  Created by Suneel on 16/11/26.
//

import Foundation

class AllChoreViewModel {
    
    var onLoadingChanged: ((Bool) -> Void)?
    var onLoadingMoreChanged: ((Bool) -> Void)?
    var onErrorToGetAllChores: ((String) -> Void)?
    var onGetAllChoresSuccess: ((GetAllChoresResponse) -> Void)?
    var onChoresUpdated: (([TaskData]) -> Void)?
    
   
    private let choreService = ChoreService()
    
    private(set) var chores: [TaskData] = []
    
    private(set) var currentPage: Int = 1
    private(set) var totalPages: Int = 1
    
    private let pageLimit: Int = 10
    
    private var isLoading = false
    private var isLoadingMore = false
    
    private var currentChildId: String?
    
    private(set) var selectedMonth = Calendar.current.component(.month, from: Date())
    private(set) var selectedYear = Calendar.current.component(.year, from: Date())
    private(set) var groupedChores: [ChoreDateGroup] = []
    
    private var hasMorePages: Bool {
        self.currentPage < self.totalPages
    }
    
    var selectedStatus: ChoreStatus = .all
    
    // MARK: - Change Date Filter

    func changeDateFilter(month: Int, year: Int, childId: String) async {

        self.selectedMonth = month
        self.selectedYear = year
        
        //Whenever month or year is changed Fetch page 1 using the newly selected filters

        await fetchAllChores(childId: childId)
    }
    
    // MARK: - Change Status
    
    func changeStatus(_ status: ChoreStatus, childId: String) async {
        
        guard selectedStatus != status else { return }
        selectedStatus = status
        
        //When status is changed fetch page 1 using the selected status, month and year.
        await fetchAllChores(childId: childId)
    }
    
    
    // MARK: - Fetch All Chores
    
    func fetchAllChores(childId: String) async {
        
        guard !isLoading, !isLoadingMore else { return }

        // Reset pagination for initial request
        self.currentChildId = childId
        self.currentPage = 1
        self.totalPages = 1
        self.chores.removeAll()
        self.groupedChores.removeAll()

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.onChoresUpdated?(self.chores)   // keep UI in sync with data
        }

        await fetchChores(childId: childId, page: 1, isFirstPage: true)
    }
    
    // MARK: - Load More Chores
    
    func loadMoreChores(childId: String) async {
        
        guard !isLoading,
              !isLoadingMore,
              hasMorePages,
              currentChildId == childId else {
            return
        }
        let nextPage = self.currentPage + 1
        await self.fetchChores(childId: childId, page: nextPage, isFirstPage: false)
    }
    
    // MARK: - API Call
    
    private func fetchChores(childId: String, page: Int, isFirstPage: Bool) async {
        
        if isFirstPage {
            self.isLoading = true
            
            DispatchQueue.main.async { [weak self] in
                self?.onLoadingChanged?(true)
            }
            
        } else {
            self.isLoadingMore = true
            
            DispatchQueue.main.async { [weak self] in
                self?.onLoadingMoreChanged?(true)
            }
        }
        
        let requestBody = GetAllChoresRequest(
            page: "\(page)",
            limit: "\(pageLimit)",
            status: selectedStatus,
            childId: childId,
            sortOrder: "ASC",
            month: "\(self.selectedMonth)",
            year: "\(self.selectedYear)"
        )
        
        do {
            // API Call
            let response = try await choreService.getAllChores(request: requestBody)
            
            // Validate Response
            guard response.data?.success ?? false,
                  let choreDetails = response.data else {
                
                let errorMessage: String
                
                if let apiError = response.error {
                    
                    switch apiError {
                        
                    case .apiError(let errorResponse):
                        errorMessage = errorResponse.message ?? "Unable to retrieve chores"
                        
                    case .requestFailed(let error):
                        errorMessage = error.localizedDescription
                        
                    case .authenticationFailed(_):
                        
                        if isFirstPage {
                            isLoading = false
                        } else {
                            isLoadingMore = false
                        }
                        
                        DispatchQueue.main.async { [weak self] in
                            self?.onLoadingChanged?(false)
                            self?.onLoadingMoreChanged?(false)
                        }
                        
                        return
                        
                    default:
                        errorMessage = "Something went wrong"
                    }
                    
                } else {
                    errorMessage = "Unable to retrieve chores"
                }
                
                if isFirstPage {
                    isLoading = false
                } else {
                    isLoadingMore = false
                }
                
//                DispatchQueue.main.async { [weak self] in
//                    self?.onLoadingChanged?(false)
//                    self?.onLoadingMoreChanged?(false)
//                    self?.onErrorToGetAllChores?(errorMessage)
//                }
                
                DispatchQueue.main.async { [weak self] in
                    self?.onLoadingChanged?(false)
                    self?.onLoadingMoreChanged?(false)
                    self?.onErrorToGetAllChores?(errorMessage)
                    if isFirstPage { self?.onChoresUpdated?(self?.chores ?? []) }  // shows NoChoresCVCell
                }
                
                return
            }
            
            // Get Tasks and Pagination
            let newTasks = choreDetails.data.tasks
            let pagination = choreDetails.data.pagination
            
            // Store Tasks
            if isFirstPage {
                self.chores = newTasks
            } else {
                self.chores.append(contentsOf: newTasks)
            }
            
            // Update Pagination
            self.currentPage = page
            self.totalPages = pagination.totalPages
            self.groupChoresByDate()
            
            print("Total chores:", self.chores.count)
            print("Grouped dates:", self.groupedChores.count)

            // Reset Loading
            isLoading = false
            isLoadingMore = false
            
            // Success
            DispatchQueue.main.async { [weak self] in
                
                self?.onLoadingChanged?(false)
                self?.onLoadingMoreChanged?(false)
                
                self?.onGetAllChoresSuccess?(choreDetails)
                self?.onChoresUpdated?(self?.chores ?? [])
            }
            
        } catch {
            
            // Network / Unknown Error
            if isFirstPage {
                isLoading = false
            } else {
                isLoadingMore = false
            }
            
            DispatchQueue.main.async { [weak self] in
                self?.onLoadingChanged?(false)
                self?.onLoadingMoreChanged?(false)
                self?.onErrorToGetAllChores?(error.localizedDescription)
            }
        }
    }
    
    private func groupChoresByDate() {
        
        let grouped = Dictionary(grouping: chores) { chore in
            String((chore.dueDate ?? "").prefix(10))
        }
        
        self.groupedChores = grouped
            .filter { !$0.key.isEmpty }
            .keys
            .sorted()
            .map { date in
                ChoreDateGroup(
                    date: date,
                    chores: grouped[date] ?? []
                )
            }
    }
    
// MARK Reset Pagination
    
    func resetPagination() {
        self.currentPage = 1
        self.totalPages = 1
        self.chores.removeAll()
        self.groupedChores.removeAll()
    }
}


struct ChoreDateGroup {
    let date: String
    let chores: [TaskData]
    
    // MARK Formatted Date for UI
    
    var formattedDate: String {
        
        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "yyyy-MM-dd"
        inputFormatter.locale = Locale(identifier: "en_US_POSIX")
        
        let outputFormatter = DateFormatter()
        outputFormatter.dateFormat = "dd MMM yyyy"
        outputFormatter.locale = Locale(identifier: "en_US")
        
        guard let dateObject = inputFormatter.date(from: date) else {
            return date
        }
        
        return outputFormatter.string(from: dateObject)
    }
}
