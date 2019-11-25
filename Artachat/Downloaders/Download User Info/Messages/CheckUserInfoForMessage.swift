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
    
    
    func checkAndDownloadUserInfoForTextMsg(textMsg: TextMessage, nameLbl: UILabel, dp: UIImageView, messages: [[TextMessage]], chatVC: ChatVC, cell: UITableViewCell?, index: Int, section: Int){
                
        cell?.addLabel(section: section, nameLbl: nameLbl, textMsg: textMsg, chatVC: chatVC, cell: cell)

        cell?.addUserImage(section: section, dp: dp, textMsg: textMsg, chatVC: chatVC)
        
        if textMsg.uid == chatVC.chatInfo.uid{
            
            textMsg.username = chatVC.chatInfo.username
            textMsg.fullname = chatVC.chatInfo.fullName
            nameLbl.text = chatVC.chatInfo.fullName ?? chatVC.chatInfo.username
            
            if let data = chatVC.chatInfo.userImage{
                let userImage = UIImage(data: data)
                textMsg.dp = userImage
                textMsg.dpID = chatVC.chatInfo.userImageID
                dp.image = userImage
            }
        }

        if textMsg.username != nil || textMsg.fullname != nil{
            cell?.removeLabelLoad()
        }
        if textMsg.dp != nil{
            cell?.removeDpLoad()
        }
        else{
            switch messages.firstIndex(where: {$0.contains(where: {$0.uid == textMsg.uid})}){
                
            case let m:
                guard let index = m else{
                    
                    fallthrough}
                if let cachedUserInfo = messages[index].first(where: {$0.uid == textMsg.uid && $0.username != nil}){
                    if let cachedUserImg = cachedUserInfo.dp{
                        textMsg.username = cachedUserInfo.username
                        textMsg.dp = cachedUserImg
                        textMsg.fullname = cachedUserInfo.fullname
                        textMsg.dpID = cachedUserInfo.dpID
                        cell?.addLabel(section: section, nameLbl: nameLbl, textMsg: textMsg, chatVC: chatVC, cell: cell)
                        cell?.addUserImage(section: section, dp: dp, textMsg: textMsg, chatVC: chatVC)
                        cell?.removeLabelLoad()
                        cell?.removeDpLoad()
                    }
                    else{
                        fallthrough
                    }
                }
                else{
                    fallthrough
                }
            default:
                cell?.addLabelAnimations(allMessages: chatVC.allMessages, index: index, section: section, uid: textMsg.uid)
                cell?.addPicAnimations(allMessages: chatVC.allMessages, index: index, section: section, uid: textMsg.uid)

                
                if !(chatVC.downloadingProfiles.contains(textMsg.uid)){
                    chatVC.downloadingProfiles.append(textMsg.uid)
                    guard let downloader = chatVC.downloader
                        else{return}
                    self.beginDownloadingUserInfo(uid: textMsg.uid, downloader: downloader, userVC: nil, feedVC: nil, friendVC: nil, chatVC: chatVC, section: section)
                }
            }
        }
    }
}

extension UITableViewCell{
    
    func addPicAnimations(allMessages: [[TextMessage]], index: Int, section: Int, uid: String){
        if index != 0{
            if allMessages[section][index - 1].uid != uid{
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
    
    func addLabelAnimations(allMessages: [[TextMessage]], index: Int, section: Int, uid: String){
            if index != allMessages[section].count - 1{
                if allMessages[section][index + 1].uid != uid{
                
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

    func addUserImage(section: Int, dp: UIImageView, textMsg: TextMessage, chatVC: ChatVC){
        
        if let index = chatVC.allMessages[section].firstIndex(where: {$0.textID == textMsg.textID}){

            if index != 0{
                if chatVC.allMessages[section][index - 1].uid != textMsg.uid{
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
    }
    
    func addLabel(section: Int, nameLbl: UILabel, textMsg: TextMessage, chatVC: ChatVC, cell: UITableViewCell?){
        
        let height = nameLbl.constraints.first(where: {$0.identifier == "Name Height"})

        if let index = chatVC.allMessages[section].firstIndex(where: {$0.textID == textMsg.textID}){
            if index != chatVC.allMessages[section].count - 1{
                if chatVC.allMessages[section][index + 1].uid != textMsg.uid{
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
        cell?.setNeedsLayout()
    }
}

