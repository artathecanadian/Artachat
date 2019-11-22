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
        
        cell?.imageHeightConstraint.constant = user.imageHeight ?? vc.view.frame.width

        if user.isPortrait ?? false{
            chatImg.contentMode = .scaleAspectFill
        }
        else{
            chatImg.contentMode = .scaleAspectFit
        }
      
        let circularProgress = cell?.circularProgress

        if let img = user.imageData{
            circularProgress?.removeFromSuperview()
            chatImg.image = UIImage(data: img)
        }
        else{
            cell?.setUpCircularProgress()
            if !tokens.contains(where: {$0 == picID}){
                tokens.append(picID)
                
                self.downloadChatImage(picturechat: cell, followingUID: user.uid, picID: picID, chatImgView: chatImg, index: index, downloader: downloader, feedVC: vc as? FeedVC, friendVC: vc as? FriendVC, userVC: vc as? UserVC, type: type){
                    tokens.removeAll(where: {$0 == picID})
                }
            }
        }
    }
    
    func downloadChatImage(picturechat: ChatWithPictureCell?, followingUID: String, picID: String, chatImgView: UIImageView, index: Int, downloader: SDWebImageDownloader?, feedVC: FeedVC?, friendVC: FriendVC?, userVC: UserVC?, type: String, completed: @escaping DownloadComplete){
               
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
                            if let imgData = data{
                                completed()
                                guard let chats = feedVC?.loadedchats ?? userVC?.loadedchats ?? friendVC?.loadedchats else{return}
                                if let index = chats.firstIndex(where: {$0.chatID == picID}){
                                    if chats.indices.contains(index){
                                        chats[index].imageData = imgData
                                        imgData.checkDirectory(picID, type: type){
                                            if let cell = self.cellForRow(at: IndexPath(row: index, section: 0)) as? ChatWithPictureCell{
                                                cell.chatPicture.image = image
                                                cell.circularProgress.removeFromSuperview()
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
}

