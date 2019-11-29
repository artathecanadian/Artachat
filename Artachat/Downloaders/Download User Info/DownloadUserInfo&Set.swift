//
//  UserInfoDownloader.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-16.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit
import SDWebImage
import Firebase
import FirebaseFirestore

extension UITableView{

    func beginDownloadingUserInfo(uid: String, downloader: SDWebImageDownloader?, userVC: UserVC?, feedVC: FeedVC?, friendVC: FriendVC?, chatVC: ChatVC?, section: Int){
        
        downloadUserInfo(uid: uid, userVC: userVC, feedVC: feedVC, downloadingPersonalDP: false, downloader: downloader, userInfo: nil, completed: {[unowned self] fullName, username, dpUID, notifID, bio, imgData in
            
            if username != nil{
                if userVC != nil{
                    userVC?.downloadingProfiles.removeAll(where: {$0 == uid})
                }
                if feedVC != nil{
                    feedVC?.downloadingProfiles.removeAll(where: {$0 == uid})
                }
                if friendVC != nil{
                    friendVC?.downloadingProfiles.removeAll(where: {$0 == uid})
                }
                if chatVC != nil{
                    chatVC?.downloadingProfiles.removeAll(where: {$0 == uid})
                }
                self.setCellUserInfo(image: imgData, info: [uid, fullName, username, dpUID], feedVC: feedVC, userVC: userVC, friendVC: friendVC, chatVC: chatVC, section: section)
            }
        })
    }
    
    func downloadUserInfo(uid: String, userVC: UserVC?, feedVC: FeedVC?, downloadingPersonalDP: Bool, downloader: SDWebImageDownloader?, userInfo: UserInfo?, completed: @escaping (String?, String?, String?, String?, String?, UIImage?) -> ()){
        
        let ref = Firestore.firestore().collection("Users").document(uid)
        
        ref.getDocument(){(document, err) in
            if err != nil{
                print("Error getting documents: \(err?.localizedDescription ?? "")") // LOCALIZED DESCRIPTION OF ERROR
                completed(nil, nil, nil, nil, nil, userInfo?.dp ?? defaultDP)
                return
            }
            else{
                let dpUID = document!["ProfilePicID"] as? String //UID OF COMMENT IMAGE
                let username = document!["Username"] as? String //COMMENTER'S USERNAME
                let fullName = document!["Full Name"] as? String
                let bio = document?["Bio"] as? String
                let notifID = document?["Notification ID"] as? String

                var options = SDWebImageOptions(arrayLiteral: [.scaleDownLargeImages, .continueInBackground])
                var storageRef: StorageReference?
                
                
                if downloadingPersonalDP{
                    options.insert(.refreshCached)
                    storageRef = Storage.storage().reference().child(uid).child("profile_pic-" + (dpUID ?? "") + ".png") //STORAGE REFERENCE OF COMMENT IMAGE
                    completed(fullName, username, dpUID, notifID, bio, userInfo?.dp ?? defaultDP)
                }
                else{
                   storageRef = Storage.storage().reference().child(uid).child("profile_pic-" + (dpUID ?? "") + "_200x200.png") //STORAGE REFERENCE OF COMMENT IMAGE
                    completed(fullName, username, dpUID, notifID, bio, nil)
                }
                
                storageRef?.downloadURL(completion: { url, error in
                    if error != nil{
                        print(error?.localizedDescription ?? "")
                        return
                    }
                    else{
                        
                        downloader?.requestImage(with: url, options: options, context: nil, progress: nil, completed: { (image, data, error, finished) in
                            if error != nil{
                                print(error?.localizedDescription ?? "") //LOCALIZED DESCRIPTION OF ERROR
                                return
                            }
                            else{
                                if userVC != nil || feedVC != nil{
                                    cache.storeImageData(toDisk: data, forKey: dpUID)
                                }
                                
                                completed(fullName, username, dpUID, notifID, bio, image ?? userInfo?.dp ?? defaultDP)
                            }
                        })
                    }
                })
            }
        }
    }
    
    
    
    func setCellUserInfo(image: UIImage?, info: [String?], feedVC: FeedVC?, userVC: UserVC?, friendVC: FriendVC?, chatVC: ChatVC?, section: Int){
        
        guard let uid = info[0] else{return}
        let fullname = info[1]
        let username = info[2]
        let dpUID = info[3]
        

        let sameIDs = userVC?.loadedchats.filter({$0.uid == uid}) ?? feedVC?.loadedchats.filter({$0.uid == uid}) ?? friendVC?.loadedchats.filter({$0.uid == uid})
        for sameID in sameIDs ?? []{
            sameID.username = username
            sameID.fullName = fullname
            sameID.userImageID = dpUID
            guard let index = (userVC?.loadedchats ?? feedVC?.loadedchats ?? friendVC?.loadedchats ?? []).firstIndex(where: {$0.chatID == sameID.chatID}) else{continue}
            sameID.index = index
        }
        
        NoChatsLoaded:
        if chatVC != nil{
            if let indices = chatVC?.allMessages.indices{
                for section in indices{
                    let sameMsgIDs = chatVC?.allMessages[section].filter({$0.uid == uid})
                    for sameMsgID in sameMsgIDs ?? []{
                        if let imageToSet = image{
                            sameMsgID.dp = imageToSet
                        }
                        if let dpUID = info[3]{
                            sameMsgID.dpID = dpUID
                        }
                        
                        sameMsgID.username = username
                        sameMsgID.fullname = fullname
                    }
                    DispatchQueue.main.async {
                        self.setForMessage(sameMsgIDs: sameMsgIDs, uid: uid, chatVC: chatVC, fullname: fullname, username: username, imageToSet: image)
                    }
                }
            }
        }
        else if feedVC != nil{
            guard let loadedChats = feedVC?.loadedchats else{break NoChatsLoaded}

            if !(loadedChats.contains(where: {$0.fullName == nil && $0.username == nil})){
                //feedVC?.removeFile(withName: "CachedFeedChats")
                loadedChats.saveAllObjects(type: "FeedChats", name: "Chats")
            }
            DispatchQueue.main.async {
                self.setForChat(uid: uid, fullname: fullname, username: username, image: image, userVC: userVC, friendVC: friendVC, feedVC: feedVC)
            }
        }
        else if friendVC != nil{
            DispatchQueue.main.async {
                self.setForChat(uid: uid, fullname: fullname, username: username, image: image, userVC: userVC, friendVC: friendVC, feedVC: feedVC)
            }
        }
    }
    
    func setForChat(uid: String, fullname: String?, username: String?, image: UIImage?, userVC: UserVC?, friendVC: FriendVC?, feedVC: FeedVC?){
        
        if let chats = userVC?.loadedchats ?? friendVC?.loadedchats ?? feedVC?.loadedchats{
            
            if let indices = indexPathsForVisibleRows{
                for index in indices{
                    if chats[index.row].uid == uid{
                        if let cell = cellForRow(at: index){
                            switch cell{
                            case let c as ChatWithTextCell:
                                c.fullName.text = fullname
                                c.username.text = "@" + (username ?? "null")
                                c.removeLabelLoad()
                                if let img = image{
                                    c.userImage.image = img
                                    c.removeDpLoad()
                                }
                            case let c as ChatWithPictureCell:
                                c.fullName.text = fullname
                                c.username.text = "@" + (username ?? "null")
                                c.removeLabelLoad()
                                if let img = image{
                                    c.userImage.image = img
                                    c.removeDpLoad()
                                }
                            default:
                                continue
                            }
                        }
                    }
                }
            }
        }
    }
    
    
    func setForMessage(sameMsgIDs: [TextMessage]?, uid: String, chatVC: ChatVC?, fullname: String?, username: String?, imageToSet: UIImage?){
        
        if let indexes = indexPathsForVisibleRows{
            for index in indexes{
                if chatVC?.allMessages[index.section][index.row].uid == uid{
                    if let cell = cellForRow(at: index){
                        switch cell{
                        case let c as PicMessageCell:
                            if let name = fullname ?? username{
                                if c.nameLbl != nil{
                                    c.nameLbl.text = name
                                    c.removeLabelLoad()
                                }
                            }
                            if let image = imageToSet{
                                if c.userImgView != nil{
                                    c.userImgView.image = image
                                    c.removeDpLoad()
                                }
                            }
                        case let c as TextMessageCell:
                            if let name = fullname ?? username{
                                if c.nameLbl != nil{
                                    c.nameLbl.text = name
                                    c.removeLabelLoad()
                                }
                            }
                            if let image = imageToSet{
                                if c.userImgView != nil{
                                    c.userImgView.image = image
                                    c.removeDpLoad()
                                }
                            }
                        default:
                            continue
                        }
                    }
                }
            }
        }
    }
}




extension UITableViewCell{
    
    
    func removeLabelLoad(){
        if let c = self as? TextMessageCell{
            c.nameSkeletonView.stopAnimating()
            c.nameSkeletonView.layer.mask = nil
        }
        else if let c = self as? PicMessageCell{
            c.nameSkeletonView.stopAnimating()
            c.nameSkeletonView.layer.mask = nil
        }
        else if let c = self as? ChatWithTextCell{
            c.nameSkeletonView.stopAnimating()
            c.nameSkeletonView.layer.mask = nil
        }
        else if let c = self as? ChatWithPictureCell{
            c.nameSkeletonView.stopAnimating()
            c.nameSkeletonView.layer.mask = nil
        }
    }
    func removeDpLoad(){
        if let c = self as? TextMessageCell{
            c.dpSkeletonView.stopAnimating()
            c.dpSkeletonView.layer.mask = nil
        }
        else if let c = self as? PicMessageCell{
            c.dpSkeletonView.stopAnimating()
            c.dpSkeletonView.layer.mask = nil
        }
        else if let c = self as? ChatWithTextCell{
            c.dpSkeletonView.stopAnimating()
            c.dpSkeletonView.layer.mask = nil
        }
        else if let c = self as? ChatWithPictureCell{
            c.dpSkeletonView.stopAnimating()
            c.dpSkeletonView.layer.mask = nil
        }
    }
}

