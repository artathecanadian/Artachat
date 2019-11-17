//
//  DownloadUserInfoForMessage.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-16.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit

extension UITableView{
    
    func checkAndDownloadUserInfoForTextMsg(textMsg: TextMessage, nameLbl: UILabel, dp: UIImageView, messages: [TextMessage], chatVC: ChatVC, cell: UITableViewCell?){
                
        if textMsg.dp != nil{
            
            dp.image = textMsg.dp
            if textMsg.fullname != nil{
                nameLbl.text = textMsg.fullname
            }
            else if textMsg.username != nil{
                nameLbl.text = textMsg.username
            }
            else{
                nameLbl.text = "null"
            }
            cell?.removeUserLoadingAnimation()

        }
        else{
            
            switch messages.contains(where: {$0.uid == textMsg.uid}){
            case true:
                let cachedUserInfo = messages.first(where: {$0.uid == textMsg.uid && $0.username != nil})
                if let cachedUserImg = cachedUserInfo?.dp{
                    textMsg.username = cachedUserInfo?.username
                    textMsg.dp = cachedUserImg
                    textMsg.fullname = cachedUserInfo?.fullname
                    textMsg.dpID = cachedUserInfo?.dpID
                    dp.image = cachedUserImg
                    nameLbl.text = cachedUserInfo?.fullname ?? cachedUserInfo?.username
                    cell?.removeUserLoadingAnimation()
                }
                else{
                    
                    fallthrough
                }
            case false:
                ((cell as? TextMessageCell)?.skeletonView ?? (cell as? PicMessageCell)?.skeletonView)?.startAnimating()

                if !(chatVC.downloadingProfiles.contains(textMsg.uid)){
                    chatVC.downloadingProfiles.append(textMsg.uid)
                    guard let downloader = chatVC.downloader
                        else{return}
                    self.beginDownloadingUserInfo(uid: textMsg.uid, downloader: downloader, userVC: nil, feedVC: nil, friendVC: nil, chatVC: chatVC)
                }
            }
        }
    }
}
