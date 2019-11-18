//
//  TextMessageCell.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-13.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import UIKit

class TextMessageCell: UITableViewCell {
    
    @IBOutlet weak var userImgView: UIImageView!
    
    @IBOutlet weak var textViewBack: UIView!
    
    @IBOutlet weak var textMsgView: UITextView!
    @IBOutlet weak var nameLbl: UILabel!
    
    @IBOutlet weak var skeletonView: SkeletonView!
    @IBOutlet var maskingViews: [UIView]!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        
        self.selectionStyle = .none
        print(self.frame.width)
   
        if maskingViews != nil{
            if let dpMask = self.maskingViews.first(where: {$0.accessibilityLabel == "Profile Picture Masking View"}){
                
                dpMask.layer.cornerRadius = dpMask.frame.height / 2
                dpMask.clipsToBounds = true
            }
        }
    }
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        
        if userImgView != nil{
            userImgView.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
        }
        textViewBack.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
    }
    
    @IBOutlet weak var trailingExpandConstraint: NSLayoutConstraint!
    @IBOutlet weak var leadingExpandConstraint: NSLayoutConstraint!
    
    
    override func layoutSubviews() {
        

        if self.reuseIdentifier == "textmsg"{
            trailingExpandConstraint.constant = self.frame.width / 7.5
        }
        else{
            leadingExpandConstraint.constant = self.frame.width / 3.75
        }
        if userImgView != nil{
            userImgView.layer.cornerRadius = userImgView.frame.height / 2
            userImgView.clipsToBounds = true
            userImgView.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
            userImgView.layer.borderWidth = userImgView.frame.height / 17.75
        }
        
        textViewBack.layer.cornerRadius = 20
        textViewBack.clipsToBounds = true
        textViewBack.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
        textViewBack.layer.borderWidth = 1.5
    }
    

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
}
