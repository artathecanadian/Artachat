//
//  ProfileHeaderView.swift
//  Artachat
//
//  Created by Artak on 2019-11-02.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import UIKit

class ProfileHeaderView: UIView {

    /*
    // Only override draw() if you perform custom drawing.
    // An empty implementation adversely affects performance during animation.
    override func draw(_ rect: CGRect) {
        // Drawing code
    }
    */
    @IBOutlet weak var userContentView: UIView!
    @IBOutlet weak var fullnameLbl: UILabel!
    @IBOutlet weak var usernameLbl: UILabel!
    @IBOutlet weak var bioView: UITextView!
    @IBOutlet weak var actionBtn: UIButton!
    @IBOutlet weak var profileImgView: UIImageView!
    
    override func awakeFromNib() {
        
    }

    
    override func layoutSubviews() {
        super.layoutSubviews()
        
        userContentView.layer.cornerRadius =  userContentView.frame.width / 25
        userContentView.clipsToBounds = true
        
        profileImgView.layer.cornerRadius =  profileImgView.frame.height / 2
        profileImgView.clipsToBounds = true
        
        
        profileImgView.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
        userContentView.backgroundColor = UIColor(named: "ProfileMask")?.withAlphaComponent(0.25)
        profileImgView.layer.borderWidth = profileImgView.frame.width / 17.75
        actionBtn.layer.cornerRadius = actionBtn.frame.height / 4
        actionBtn.clipsToBounds = true
    }
}
