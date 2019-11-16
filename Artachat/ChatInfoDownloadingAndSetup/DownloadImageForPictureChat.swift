//
//  DownloadImageForPictureChat.swift
//  Artachat
//
//  Created by Artak on 2019-11-01.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit
import Firebase
import SDWebImage


extension UITableView{
    func checkAndDownloadChatImage(user: GroupChat, chatImg: UIImageView, vc: UIViewController, picID: String, cell: ChatWithPictureCell?, index: Int, type: String){
        
        guard var tokens = (vc as? FeedVC)?.tokens ?? (vc as? UserVC)?.tokens ?? (vc as? FriendVC)?.tokens
            else {return}
        guard let downloader = (vc as? FeedVC)?.downloader ?? (vc as? UserVC)?.downloader ?? (vc as? FriendVC)?.downloader
            else {return}
        guard let loadedchats = (vc as? FeedVC)?.loadedchats ?? (vc as? UserVC)?.loadedchats ?? (vc as? FriendVC)?.loadedchats
            else {return}
        guard let circularProgress = cell?.circularProgress
        else {return}

        if let img = user.imageData{
            circularProgress.removeFromSuperview()
            if chatImg.image != UIImage(data: img){
                chatImg.image = UIImage(data: img)
            }
            else{
                return
            }
        }
        else{
            cell?.setUpCircularProgress()
            if !tokens.contains(where: {$0 == picID}){
                tokens.append(picID)
                self.downloadChatImage(picturechat: cell, followingUID: user.uid, picID: picID, chatImgView: chatImg, index: index, downloader: downloader, loadedchats: loadedchats, type: type){
                    tokens.removeAll(where: {$0 == picID})
                }
            }
        }
    }
    
    func downloadChatImage(picturechat: ChatWithPictureCell?, followingUID: String, picID: String, chatImgView: UIImageView, index: Int, downloader: SDWebImageDownloader?, loadedchats: [GroupChat], type: String, completed: @escaping DownloadComplete){
               
        if picturechat != nil{
            picturechat?.circularProgress.isHidden = false
            let cp = picturechat?.circularProgress
            let ref = Storage.storage().reference()
            ref.child(followingUID + "/" + "CHAT-" + picID + "/" + "CHAT-" + picID + ".jpg").downloadURL(completion: { url, error in
                if error != nil{
                    print(error?.localizedDescription ?? "")
                    completed()
                }
                else{
                    var dub: CGFloat = 0
                    var oldDub: CGFloat = 0
                    downloader?.requestImage(with: url, options: [.highPriority, .continueInBackground], context: nil, progress: { (receivedSize: Int, expectedSize: Int, link) -> Void in
                        dub = CGFloat(receivedSize) / CGFloat(expectedSize)
                        print("Progress \(dub)")
                        print("Old Progress \(oldDub)")
                        DispatchQueue.main.sync {
                            cp?.setProgressWithAnimation(duration: 0.0, value: dub, from: oldDub, finished: true){
                                oldDub = dub
                            }
                        }
                    }, completed: { (image, data, error, finished) in
                        if error != nil{
                            print(error?.localizedDescription ?? "")
                            completed()
                        }
                        else{
                            if image != nil{
                                if loadedchats.indices.contains(index){
                                    completed()
                                    loadedchats[index].imageData = image!.jpegData(compressionQuality: 0.8)
                                    if let imgData = data{
                                        imgData.checkDirectory(picID, type: type){
                                            if self.cellForRow(at: IndexPath(row: index, section: 0)) != nil{
                                                self.performBatchUpdates({
                                                    self.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
                                                }, completion: nil)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    })
                }
            })
        }
        else{
            completed()
        }
    }
    
    
    
    func checkAndDownloadMessageImage(msgInfo: TextMessage, chatVC: ChatVC, cell: PicMessageCell?, index: Int){
        
        guard let downloader = chatVC.downloader else{return}
        let messages = chatVC.messages
        var tokens = chatVC.tokens
        let picID = msgInfo.textID
        guard let msgImg = cell?.textImgView else{return}
        guard let circularProgress = cell?.circularProgress else {return}
        let aspectRatio = msgInfo.aspectRatio ?? 1.0
        
        if cell?.aspectConstraint.multiplier != aspectRatio{
            cell?.aspectConstraint.isActive = false
            cell?.aspectConstraint = msgImg.heightAnchor.constraint(equalTo: msgImg.widthAnchor, multiplier: aspectRatio)
            cell?.aspectConstraint.isActive = true
        }
        
        if let img = msgInfo.messageImg{
            circularProgress.removeFromSuperview()
            if msgImg.image != img{
                msgImg.image = img
            }
            else{
                return
            }
        }
        else{
            cell?.setUpCircularProgress()
            if !tokens.contains(where: {$0 == picID}){
                tokens.append(picID)
                self.downloadMessageImage(cell: cell, followingUID: chatVC.chatInfo.uid, picID: picID, msgImgView: msgImg, index: index, downloader: downloader, messages: messages, chatID: chatVC.chatInfo.chatID){
                    tokens.removeAll(where: {$0 == picID})
                }
            }
        }
    }
    
    func downloadMessageImage(cell: PicMessageCell?, followingUID: String, picID: String, msgImgView: UIImageView, index: Int, downloader: SDWebImageDownloader?, messages: [TextMessage], chatID: String, completed: @escaping DownloadComplete){
        
        if cell != nil{
            cell?.circularProgress.isHidden = false
            let cp = cell?.circularProgress
            let ref = Storage.storage().reference()
            ref.child(followingUID + "/" + "CHAT-" + chatID + "/" + "Messages" + "/" + "TEXT-" + picID + ".jpg").downloadURL(completion: { url, error in
                if error != nil{
                    print(error?.localizedDescription ?? "")
                    
                    completed()
                }
                else{
                    var dub: CGFloat = 0
                    var oldDub: CGFloat = 0
                    downloader?.requestImage(with: url, options: [.highPriority, .continueInBackground], context: nil, progress: { (receivedSize: Int, expectedSize: Int, link) -> Void in
                        dub = CGFloat(receivedSize) / CGFloat(expectedSize)
                        print("Progress \(dub)")
                        print("Old Progress \(oldDub)")
                        DispatchQueue.main.sync {
                            cp?.setProgressWithAnimation(duration: 0.0, value: dub, from: oldDub, finished: true){
                                oldDub = dub
                            }
                        }
                    }, completed: { (image, data, error, finished) in
                        if error != nil{
                            print(error?.localizedDescription ?? "")
                            completed()
                        }
                        else{
                            if image != nil{
                                if messages.indices.contains(index){
                                    completed()
                                    messages[index].messageImg = image
                                    if self.cellForRow(at: IndexPath(row: index, section: 0)) != nil{
                                        self.performBatchUpdates({
                                            self.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
                                        }, completion: nil)
                                    }
                                }
                            }
                        }
                    })
                }
            })
        }
        else{
            completed()
        }
    }
}

