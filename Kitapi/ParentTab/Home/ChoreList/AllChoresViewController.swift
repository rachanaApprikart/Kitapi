//
//  AllChoresViewController.swift
//  Kitapi
//
//  Created by Suneel on 15/11/26.
//

import UIKit
import DropDown

class AllChoresViewController: UIViewController {
    
    @IBOutlet weak var appBGView: UIView!
    @IBOutlet weak var activityView: UIView!
    @IBOutlet weak var activityIndicatorView: UIActivityIndicatorView!
    
    @IBOutlet weak var headerView: UIView!
    @IBOutlet weak var monthButton: UIButton!
    @IBOutlet weak var yearButton: UIButton!
    
    @IBOutlet weak var choreTitleLabel: UILabel!
    @IBOutlet weak var backButton: UIButton!
    @IBOutlet weak var allChoresCV: UICollectionView!
    @IBOutlet weak var statusCV: UICollectionView!
    
    private let monthDropDown = DropDown()
    private let yearDropDown = DropDown()

    private let months = Calendar.current.monthSymbols
    private let startYear = 2026

    private var selectedMonth = Calendar.current.component(.month, from: Date())
    private var selectedYear = Calendar.current.component(.year, from: Date())
    
    private let allChoresViewModel = AllChoreViewModel()
    private var selectedIndexPath: IndexPath? = IndexPath(item: 0, section: 0)
    
    static var sbIdentifier: String {
        return String(describing: AllChoresViewController.self)
    }
    
    private let choreStatuses: [ChoreStatus] = [.all, .upcoming, .pending, .completed, .rejected, .overdue]
    private var selectedStatus: ChoreStatus = .all
    
    override func viewDidLoad() {
        super.viewDidLoad()
        self.setAllChoresVCUI()
        self.bindViewModel()
        self.fetchChoresForSelectedChild()
    }
    
    @IBAction func backAction(_ sender: UIButton) {
        self.navigationController?.popToRootViewController(animated: true)
    }
    
    @IBAction func monthAction(_ sender: UIButton) {
        self.monthDropDown.show()
    }
    
    @IBAction func yearAction(_ sender: UIButton) {
        self.yearDropDown.show()
    }
    
    private func fetchChoresForSelectedChild() {
        
        guard let childId = ChildManager.shared.selectedChild?.id else {
            return
        }
        Task {
            await self.allChoresViewModel.fetchAllChores(childId: childId)
        }
    }
    
    private func fetchChoresWithDateFilter() {

        guard let childId = ChildManager.shared.selectedChild?.id else {
            return
        }

        Task {
            await self.allChoresViewModel.changeDateFilter(
                month: self.selectedMonth,
                year: self.selectedYear,
                childId: childId
            )
        }
    }
    
    private func bindViewModel() {
        
        self.allChoresViewModel.onLoadingChanged = { [weak self] isLoadings in
            guard let self = self else { return }
            isLoadings ? self.showActivityIndicator() : self.hideActivityIndicator()
        }
        
        self.allChoresViewModel.onLoadingMoreChanged = { [weak self] isLoadingsMore in
            guard let self = self else { return }
            isLoadingsMore ? self.showActivityIndicator() : self.hideActivityIndicator()
        }
        
        self.allChoresViewModel.onErrorToGetAllChores = { errorMessage in
            MessageManager.shared.show(message: errorMessage)
        }
        
        self.allChoresViewModel.onGetAllChoresSuccess = { [weak self] choreList in
            guard let self = self else { return }
            self.allChoresCV.reloadData()
        }
        
        self.allChoresViewModel.onChoresUpdated = { [weak self] tasks in
            guard let self = self else { return }
            self.allChoresCV.reloadData()
        }
    }
}


extension AllChoresViewController: UICollectionViewDataSource , UICollectionViewDelegate, UICollectionViewDelegateFlowLayout {
    
    func numberOfSections(in collectionView: UICollectionView) -> Int {
        if collectionView === self.statusCV { return 1 }
        return max(self.allChoresViewModel.groupedChores.count, 1)
    }
    
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        
        if collectionView === self.statusCV { return self.choreStatuses.count }
        
        let groups = self.allChoresViewModel.groupedChores
        if groups.isEmpty { return 1 }
        guard section < groups.count else { return 0 }
        return groups[section].chores.count
    }
    
    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        
        if collectionView === statusCV {
              guard let cell = collectionView.dequeueReusableCell(
                  withReuseIdentifier: ChoreStatusCVCell.reUseIdentifier, for: indexPath
              ) as? ChoreStatusCVCell else { return UICollectionViewCell() }

              let status = choreStatuses[indexPath.item]
              cell.configureStatusFilter(title: status.title, isSelected: status == selectedStatus)
              return cell
          }

        let groups = self.allChoresViewModel.groupedChores

          if groups.isEmpty {
              let noChoreCell = collectionView.dequeueReusableCell(
                  withReuseIdentifier: NoChoresCVCell.reUseIdentifier, for: indexPath
              ) as? NoChoresCVCell ?? UICollectionViewCell()
              return noChoreCell
          }

          guard indexPath.section < groups.count,
                indexPath.item < groups[indexPath.section].chores.count,
                let cell = collectionView.dequeueReusableCell(
                  withReuseIdentifier: ChoreListCVCell.reUseIdentifier, for: indexPath
                ) as? ChoreListCVCell else { return UICollectionViewCell() }

          cell.configureViewAllChores(with: groups[indexPath.section].chores[indexPath.item])
          return cell
    }
    
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard collectionView === statusCV else { return }
        
        let status = choreStatuses[indexPath.item]
        guard status != selectedStatus else { return }
        
        selectedStatus = status
        statusCV.reloadData()   // safe now, and it keeps the scroll offset
        statusCV.scrollToItem(at: indexPath, at: .centeredHorizontally, animated: true)
        
        guard let childId = ChildManager.shared.selectedChild?.id else { return }
        Task { await allChoresViewModel.changeStatus(status, childId: childId) }
    }
    
    func collectionView(_ collectionView: UICollectionView, willDisplay cell: UICollectionViewCell,
                        forItemAt indexPath: IndexPath) {
        
        // Pagination applies only to the chore list
        guard collectionView === allChoresCV else { return }
        
        let groups = self.allChoresViewModel.groupedChores
        
        guard !groups.isEmpty,
              indexPath.section == groups.count - 1,
              indexPath.item == groups[indexPath.section].chores.count - 1,
              let childId = ChildManager.shared.selectedChild?.id else { return }
        
        Task {
            await self.allChoresViewModel.loadMoreChores(childId: childId)
        }
    }
    
    func collectionView(_ collectionView: UICollectionView, viewForSupplementaryElementOfKind kind: String, at indexPath: IndexPath) -> UICollectionReusableView {
        
        guard collectionView === self.allChoresCV else {
            return UICollectionReusableView()
        }
        
        guard kind == UICollectionView.elementKindSectionHeader else {
            return UICollectionReusableView()
        }
        
        guard let headerView = collectionView.dequeueReusableSupplementaryView(ofKind: kind, withReuseIdentifier: Header2CVReusableView.reUseIdentifier, for: indexPath) as? Header2CVReusableView else {
            return UICollectionReusableView()
        }
        let groups = allChoresViewModel.groupedChores
        if indexPath.section < groups.count {
            headerView.headerLabel.text = groups[indexPath.section].formattedDate
        }
        return headerView
    }
    
    func collectionView(_ collectionView: UICollectionView,
                         layout collectionViewLayout: UICollectionViewLayout,
                         sizeForItemAt indexPath: IndexPath) -> CGSize {
         let title = self.choreStatuses[indexPath.item].title
         let font = UIFont(name: Fonts.urbanistSemiBold, size: 14) ?? .systemFont(ofSize: 14)
         let textWidth = (title as NSString).size(withAttributes: [.font: font]).width
         return CGSize(width: ceil(textWidth) + 50, height: 45)
     }
}

//MARK: UI

extension AllChoresViewController {
    
    private func setAllChoresVCUI() {
        
        self.setChoreListCV()
        self.setDateDropdowns()
        self.setStatusCV()
        self.appBGView.setGradientBackground()
        
        self.choreTitleLabel.textColor = .headerLabekColor
        self.choreTitleLabel.textAlignment = .left
        self.choreTitleLabel.numberOfLines = 1
        self.choreTitleLabel.font = UIFont(name: Fonts.urbanistBold, size: 24)
        self.choreTitleLabel.text = "Chores"
        
        self.monthButton.layer.cornerRadius = 15
        self.monthButton.titleLabel?.font = UIFont(name: Fonts.urbanistRegular, size: 14)
        self.monthButton.setTitleColor(.buttonTitleColor, for: .normal)
        self.monthButton.layer.borderWidth = 1
        self.monthButton.layer.borderColor = UIColor.buttonBorderColor.cgColor
        
        self.yearButton.layer.cornerRadius = 15
        self.yearButton.titleLabel?.font = UIFont(name: Fonts.urbanistRegular, size: 14)
        self.yearButton.setTitleColor(.buttonTitleColor, for: .normal)
        self.yearButton.layer.borderWidth = 1
        self.yearButton.layer.borderColor = UIColor.buttonBorderColor.cgColor
    }
    
    private func setStatusCV() {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .horizontal
        layout.minimumInteritemSpacing = 10
        layout.minimumLineSpacing = 10
        layout.sectionInset = UIEdgeInsets(top: 8, left: 16, bottom: 8, right: 16)

        self.statusCV.collectionViewLayout = layout
        statusCV.dataSource = self
        statusCV.delegate = self
        statusCV.showsHorizontalScrollIndicator = false
        statusCV.register(ChoreStatusCVCell.nibFile, forCellWithReuseIdentifier: ChoreStatusCVCell.reUseIdentifier)
    }
    
    private func setChoreListCV() {
        self.allChoresCV.dataSource = self
        self.allChoresCV.delegate = self
        self.allChoresCV.showsVerticalScrollIndicator = false
        self.allChoresCV.showsHorizontalScrollIndicator = false

        self.allChoresCV.register(ChoreListCVCell.nibFile, forCellWithReuseIdentifier: ChoreListCVCell.reUseIdentifier)
        self.allChoresCV.register(NoChoresCVCell.nibFile, forCellWithReuseIdentifier: NoChoresCVCell.reUseIdentifier)
        self.allChoresCV.register(Header2CVReusableView.nibFile, forSupplementaryViewOfKind: UICollectionView.elementKindSectionHeader, withReuseIdentifier: Header2CVReusableView.reUseIdentifier)
        
        self.allChoresCV.collectionViewLayout = self.makeLayout()
    }
    
    private func setDateDropdowns() {
        
        let currentYear = Calendar.current.component(.year, from: Date())
        
        // MARK: Month Dropdown
        
        self.monthDropDown.anchorView = monthButton
        self.monthDropDown.dataSource = months
        self.monthDropDown.direction = .bottom
        
        self.monthButton.setTitle(months[selectedMonth - 1], for: .normal)
        
        self.monthDropDown.selectionAction = { [weak self] index, item in
            
            guard let self = self else { return }
            
            self.selectedMonth = index + 1
            self.monthButton.setTitle(item, for: .normal)
            
            self.fetchChoresWithDateFilter()
        }
        
        // MARK: Year Dropdown
        
        self.yearDropDown.anchorView = yearButton
        self.yearDropDown.dataSource = Array(startYear...max(startYear, currentYear)).map { "\($0)" }
        self.yearDropDown.direction = .bottom
        
        self.yearButton.setTitle("\(selectedYear)", for: .normal)
        
        self.yearDropDown.selectionAction = { [weak self] index, item in
            
            guard let self = self,
                  let year = Int(item) else { return }
            
            self.selectedYear = year
            self.yearButton.setTitle(item, for: .normal)
            
            self.fetchChoresWithDateFilter()
        }
    }
    
    private func makeLayout() -> UICollectionViewLayout {
        
        UICollectionViewCompositionalLayout { [weak self] _, _ in
            guard let self else { return nil }
            return self.allChoresViewModel.groupedChores.isEmpty
            ? self.makeVerticalSectionForNoChores()
            : self.makeVerticalSection()
        }
    }
    
    private func makeVerticalSection() -> NSCollectionLayoutSection {

        let itemSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0), heightDimension: .estimated(70))
        let item = NSCollectionLayoutItem(layoutSize: itemSize)

        let groupSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0), heightDimension: .estimated(70))

        let group = NSCollectionLayoutGroup.vertical(layoutSize: groupSize,subitems: [item])
        let section = NSCollectionLayoutSection(group: group)

        section.interGroupSpacing = 12
        section.contentInsets = NSDirectionalEdgeInsets(top: 0, leading: 16, bottom: 16, trailing: 16)
        section.boundarySupplementaryItems = [makeSectionHeader()]
        return section
    }

    private func makeVerticalSectionForNoChores() -> NSCollectionLayoutSection {

        let itemSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0), heightDimension: .fractionalHeight(1.0))
        let item = NSCollectionLayoutItem(layoutSize: itemSize)

        let groupSize = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1.0), heightDimension: .fractionalHeight(1.0))

        let group = NSCollectionLayoutGroup.vertical(layoutSize: groupSize,subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        return section
    }
    
    private func makeSectionHeader() -> NSCollectionLayoutBoundarySupplementaryItem {
        let headerSize = NSCollectionLayoutSize(
            widthDimension: .fractionalWidth(1.0),
            heightDimension: .estimated(50)
        )
        return NSCollectionLayoutBoundarySupplementaryItem(
            layoutSize: headerSize,
            elementKind: UICollectionView.elementKindSectionHeader,
            alignment: .top
        )
    }

    private func showActivityIndicator() {
        self.activityView.isHidden = false
        self.activityIndicatorView.startAnimating()
        self.view.bringSubviewToFront(self.activityView)
    }
    
    private func hideActivityIndicator() {
        self.activityView.isHidden = true
        self.activityIndicatorView.stopAnimating()
        self.view.sendSubviewToBack(self.activityView)
    }
}
extension ChoreStatus {

    var title: String {
        switch self {
        case .all:       return "All"
        case .upcoming:  return "Upcoming"
        case .pending:   return "Pending"
        case .completed: return "Completed"
        case .rejected:  return "Rejected"
        case .overdue:   return "Overdue"
        }
    }
}
