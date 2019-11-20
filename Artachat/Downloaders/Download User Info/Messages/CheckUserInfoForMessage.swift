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
    
    
    func checkAndDownloadUserInfoForTextMsg(textMsg: TextMessage, nameLbl: UILabel, dp: UIImageView, messages: [TextMessage], chatVC: ChatVC, cell: UITableViewCell?, index: Int){
                
        cell?.addLabel(index: index, nameLbl: nameLbl, textMsg: textMsg, chatVC: chatVC)

        cell?.addUserImage(index: index, dp: dp, textMsg: textMsg, chatVC: chatVC)

        if textMsg.dp != nil{
            cell?.removeDpLoad()
            cell?.removeLabelLoad()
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
                    cell?.addLabel(index: index, nameLbl: nameLbl, textMsg: textMsg, chatVC: chatVC)
                    cell?.addUserImage(index: index, dp: dp, textMsg: textMsg, chatVC: chatVC)
                    cell?.removeLabelLoad()
                    cell?.removeDpLoad()
                }
                else{
                    fallthrough
                }
            case false:
                
                cell?.addLabelAnimations(messages: chatVC.messages, index: index, uid: textMsg.uid)
                cell?.addPicAnimations(messages: chatVC.messages, index: index, uid: textMsg.uid)

                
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

extension UITableViewCell{
    
    func addPicAnimations(messages: [TextMessage], index: Int, uid: String){
        if index != 0{
            if messages[index - 1].uid != uid{
                //((self as? TextMessageCell)?.dpSkeletonView)
                (((self as? TextMessageCell)?.dpSkeletonView) ?? ((self as? PicMessageCell)?.dpSkeletonView))?.startAnimating()
            }
            else{
                self.removeDpLoad()
            }
        }
        else{
            (((self as? TextMessageCell)?.dpSkeletonView) ?? ((self as? PicMessageCell)?.dpSkeletonView))?.startAnimating()
        }
    }
    
    func addLabelAnimations(messages: [TextMessage], index: Int, uid: String){
        if index != messages.count - 1{
            if messages[index + 1].uid != uid{
                
                (((self as? TextMessageCell)?.nameSkeletonView) ?? ((self as? PicMessageCell)?.nameSkeletonView))?.startAnimating()
            }
            else{
                self.removeLabelLoad()
            }
        }
        else{
            (((self as? TextMessageCell)?.nameSkeletonView) ?? ((self as? PicMessageCell)?.nameSkeletonView))?.startAnimating()
        }
    }

    func addUserImage(index: Int, dp: UIImageView, textMsg: TextMessage, chatVC: ChatVC){
        
        if index != 0{
            if chatVC.messages[index - 1].uid != textMsg.uid{
                dp.isHidden = false
                dp.image = textMsg.dp
            }
            else{
                dp.isHidden = true
            }
        }
        else{
            dp.image = textMsg.dp
            dp.isHidden = false
        }
    }
    
    func addLabel(index: Int, nameLbl: UILabel, textMsg: TextMessage, chatVC: ChatVC){
        
        let height = nameLbl.constraints.first(where: {$0.identifier == "Name Height"})

        if index != chatVC.messages.count - 1{
            if chatVC.messages[index + 1].uid != textMsg.uid{
                nameLbl.isHidden = false
                height?.constant = 20
                
                if textMsg.fullname != nil{
                    nameLbl.text = textMsg.fullname
                }
                else if textMsg.username != nil{
                    nameLbl.text = textMsg.username
                }
                else{
                    //nameLbl.text = "null"
                }
            }
            else{
                nameLbl.isHidden = true
                height?.constant = 0
            }
        }
        else{
            nameLbl.isHidden = false
            height?.constant = 20

            if textMsg.fullname != nil{
                nameLbl.text = textMsg.fullname
            }
            else if textMsg.username != nil{
                nameLbl.text = textMsg.username
            }
            else{
                //nameLbl.text =
            }
        }
    }
}

