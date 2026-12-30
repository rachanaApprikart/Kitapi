//
//  NoChoresCVCell.swift
//  Kitapi
//
//  Created by Suneel on 14/12/26.
//

import UIKit

class NoChoresCVCell: UICollectionViewCell {

    @IBOutlet weak var messageLabel: UILabel!
    @IBOutlet weak var subtitleLabel: UILabel!
    
    static var reUseIdentifier: String {
        return String(describing: NoChoresCVCell.self)
    }
        
    static var nibFile: UINib {
        return UINib(nibName: NoChoresCVCell.reUseIdentifier, bundle: nil)
    }
    
    override func awakeFromNib() {
        super.awakeFromNib()
        self.setNoChoresUI()
    }

}


extension NoChoresCVCell {
    
    private func setNoChoresUI() {
        
        self.messageLabel.textAlignment = .center
        self.messageLabel.textColor = .headerLabekColor
        self.messageLabel.numberOfLines = 1
        self.messageLabel.font = UIFont(name: Fonts.urbanistBold, size: 20)
        self.messageLabel.text = "No chores"
        
        self.subtitleLabel.textAlignment = .center
        self.subtitleLabel.textColor = .textColor
        self.subtitleLabel.numberOfLines = 1
        self.subtitleLabel.font = UIFont(name: Fonts.urbanistMedium, size: 14)
        self.subtitleLabel.text = "No chores found for the selected filters."
    }
}
