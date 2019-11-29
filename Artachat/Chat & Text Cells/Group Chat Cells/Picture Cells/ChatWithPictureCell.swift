//
//  GroupChatCell.swift
//  Pictomap
//
//  Created by Artak on 2018-12-17.
//  Copyright © 2018 artacorp. All rights reserved.
//

import UIKit
import FirebaseUI

class ChatWithPictureCell: UITableViewCell {

    @IBOutlet weak var quickLikechatBtn: UIButton!
    
    @IBOutlet var dpMaskingViews: [UIView]!
    
    @IBOutlet var nameMaskingViews: [UIView]!
    
    @IBOutlet weak var activeSymbol: UIView!
    
    @IBOutlet weak var timestampLbl: UILabel!
    
    @IBOutlet weak var dpSkeletonView: SkeletonView!
    
    @IBOutlet weak var nameSkeletonView: SkeletonView!
    
    @IBOutlet weak var joinChatBtn: UIButton!
    
    @IBOutlet weak var activeLbl: UILabel!
    
    @IBOutlet weak var userImage: UIImageView!
    @IBOutlet weak var fullName: UILabel!
    @IBOutlet weak var username: UILabel!
    @IBOutlet weak var chatPicture: UIImageView!
    @IBOutlet weak var chatCaption: UITextView!
    let circularProgress = CircularProgress(frame: CGRect(x: 0, y: 0, width: 80, height: 80))

    @IBOutlet weak var imageHeightConstraint: NSLayoutConstraint!
    
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
        
        
        if let dpMask = self.dpMaskingViews.first{
            dpMask.layer.cornerRadius = dpMask.frame.height / 2
            dpMask.clipsToBounds = true
        }
       setUpCircularProgress()

    }
    
    func setUpCircularProgress(){
        
        if !self.chatPicture.subviews.contains(circularProgress){
            circularProgress.isHidden = true
            circularProgress.progressColor = (UIColor(named: "loadingColor") ?? UIColor(red: 0.4235, green: 0.7863, blue: 0.9882, alpha: 1)) /* #e0e0e0 */
            circularProgress.trackColor = UIColor.systemFill
            circularProgress.translatesAutoresizingMaskIntoConstraints = false
            self.chatPicture.addSubview(circularProgress)
            self.bringSubviewToFront(circularProgress)
            NSLayoutConstraint.activate([
                circularProgress.heightAnchor.constraint(equalToConstant: 80),
                circularProgress.widthAnchor.constraint(equalToConstant: 80),
                circularProgress.centerXAnchor.constraint(equalTo: self.chatPicture.centerXAnchor),
                circularProgress.centerYAnchor.constraint(equalTo: self.chatPicture.centerYAnchor)
            ])
        }
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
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
        self.activeSymbol.layer.cornerRadius = self.activeSymbol.frame.height / 2
        self.activeSymbol.clipsToBounds = true

        //self.circularProgress.center.y = self.chatPicture.center.y
        //self.circularProgress.center.x = self.chatPicture.center.x

        
    }
    
    override func prepareForReuse() {
        super.prepareForReuse()
        chatPicture.image = nil
        //Stop or reset anything else that is needed here
    }

}
