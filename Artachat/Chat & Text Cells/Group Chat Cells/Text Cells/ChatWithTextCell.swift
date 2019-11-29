//
//  ChatWithTextCell.swift
//  Pictomap
//
//  Created by Artak on 2018-12-17.
//  Copyright © 2018 artacorp. All rights reserved.
//

import UIKit

class ChatWithTextCell: UITableViewCell {

    @IBOutlet weak var quickLikechatBtn: UIButton!
       
    @IBOutlet var dpMaskingViews: [UIView]!
       
    @IBOutlet var nameMaskingViews: [UIView]!

       
    @IBOutlet weak var dpSkeletonView: SkeletonView!
    
    @IBOutlet weak var nameSkeletonView: SkeletonView!

       
    @IBOutlet weak var joinChatBtn: UIButton!
       
    @IBOutlet weak var timestampLbl: UILabel!
    
    @IBOutlet weak var activeSymbol: UIView!
    
    @IBOutlet weak var activeLbl: UILabel!
    @IBOutlet weak var  userImage: UIImageView!
       @IBOutlet weak var fullName: UILabel!
       @IBOutlet weak var username: UILabel!
  
    @IBOutlet weak var chatCaption: UITextView!

    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        
     if let dpMask = self.dpMaskingViews.first{
             dpMask.layer.cornerRadius = dpMask.frame.height / 2
             dpMask.clipsToBounds = true
         }
        
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        userImage.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
    }
    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        self.userImage.layer.cornerRadius = self.userImage.frame.height / 2
        self.userImage.clipsToBounds = true
        self.userImage.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
        self.userImage.layer.borderWidth = self.userImage.frame.height / 17.75
        self.username.layer.cornerRadius = self.username.frame.height / 3
        self.username.clipsToBounds = true
        self.fullName.layer.cornerRadius = self.fullName.frame.height / 3
        self.fullName.clipsToBounds = true
        
        self.activeSymbol.layer.cornerRadius = self.activeSymbol.frame.height / 2
        self.activeSymbol.clipsToBounds = true
       
        
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
}
