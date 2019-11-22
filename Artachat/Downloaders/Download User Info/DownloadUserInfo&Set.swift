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
        
        self.downloadUserInfo(uid: uid, downloadingPersonalDP: false, downloader: downloader, userInfo: nil, completed: { fullName, username, dpUID, notifID, bio, imgData in
            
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
    
    func downloadUserInfo(uid: String, downloadingPersonalDP: Bool, downloader: SDWebImageDownloader?, userInfo: UserInfo?, completed: @escaping (String?, String?, String?, String?, String?, Data) -> ()){
        
        let ref = Firestore.firestore().collection("Users").document(uid)
        let defaultData = defaultDP!.jpegData(compressionQuality: 0.5)!
        ref.getDocument(){ (document, err) in
            if err != nil{
                print("Error getting documents: \(err?.localizedDescription ?? "")") // LOCALIZED DESCRIPTION OF ERROR
                completed(nil, nil, nil, nil, nil, defaultData)
                return
            }
            else{
                let dpUID = document!["ProfilePicID"] as? String //UID OF COMMENT IMAGE
                let ref = Storage.storage().reference().child(uid).child("profile_pic-" + (dpUID ?? "") + ".png") //STORAGE REFERENCE OF COMMENT IMAGE
                let username = document!["Username"] as? String //COMMENTER'S USERNAME
                let fullName = document!["Full Name"] as? String
                let bio = document?["Bio"] as? String
                let notifID = document?["Notification ID"] as? String
                switch downloadingPersonalDP{
                    
                case true:
                    if uid == userInfo?.uid{
                        if dpUID == userInfo?.dpID && userInfo?.dp != nil{
                            completed(fullName, username, dpUID, notifID, bio, userInfo?.dp?.jpegData(compressionQuality: 0.5) ?? defaultData)
                            return
                        }
                        else{ fallthrough }
                    }
                    else{ fallthrough }
                case false:
                    ref.downloadURL(completion: { url, error in
                        if error != nil{
                            print(error?.localizedDescription ?? "")
                            completed(fullName, username, dpUID, notifID, bio, defaultData)
                        }
                        else{
                            downloader?.requestImage(with: url, options: [.scaleDownLargeImages, .continueInBackground], context: nil, progress: nil, completed: { (image, data, error, finished) in
                                if error != nil{
                                    print(error?.localizedDescription ?? "") //LOCALIZED DESCRIPTION OF ERROR
                                    completed(fullName, username, dpUID, notifID, bio, defaultData)
                                }
                                else{
                                    completed(fullName, username, dpUID, notifID, bio, image?.jpegData(compressionQuality: 0.5) ?? defaultData)
                                }
                            })
                        }
                    })
                }
            }
        }
    }
    
    func setCellUserInfo(image: Data?, info: [String?], feedVC: FeedVC?, userVC: UserVC?, friendVC: FriendVC?, chatVC: ChatVC?, section: Int){
        
        guard let uid = info[0] else{return}
        let fullname = info[1]
        let username = info[2]
        guard let imageToSet = image else{return}

        let sameIDs = userVC?.loadedchats.filter({$0.uid == uid}) ?? feedVC?.loadedchats.filter({$0.uid == uid}) ?? friendVC?.loadedchats.filter({$0.uid == uid})
        for sameID in sameIDs ?? []{
            sameID.userImage = imageToSet
            sameID.username = username
            sameID.fullName = fullname
            if let dpUID = info[3]{
                sameID.userImageID = dpUID
            }
            guard let index = (userVC?.loadedchats ?? feedVC?.loadedchats ?? friendVC?.loadedchats ?? []).firstIndex(where: {$0.chatID == sameID.chatID}) else{continue}
            sameID.index = index
        }
        
        let sameMsgIDs = chatVC?.allMessages[section].filter({$0.uid == uid})
        for sameMsgID in sameMsgIDs ?? []{
            sameMsgID.dp = UIImage(data: imageToSet)
            sameMsgID.username = username
            sameMsgID.fullname = fullname
            if let dpUID = info[3]{
                sameMsgID.dpID = dpUID
            }
            guard let index = chatVC?.allMessages[section].firstIndex(where: {$0.textID == sameMsgID.textID})
                else{continue}
            sameMsgID.index = index
        }
        
        NotAllFeedCellInfoLoaded:
        if feedVC != nil{
            if !(feedVC?.loadedchats.contains(where: {$0.userImage == nil && $0.fullName == nil && $0.username == nil}) ?? false){
                guard let loadedChats = feedVC?.loadedchats else{break NotAllFeedCellInfoLoaded}
                //feedVC?.removeFile(withName: "CachedFeedChats")
                loadedChats.saveAllObjects(type: "FeedChats", name: "Chats")
            }
            self.setForChat(uid: uid, fullname: fullname, username: username, imageToSet: imageToSet, userVC: userVC, friendVC: friendVC, feedVC: feedVC)
        }
        
        NotAllUserCellInfoLoaded:
        if userVC != nil{
            if !(userVC?.loadedchats.contains(where: {$0.userImage == nil && $0.fullName == nil && $0.username == nil}) ?? false){
                    guard let loadedChats = userVC?.loadedchats else{
                        break NotAllUserCellInfoLoaded
                    }//
                //userVC?.removeFile(withName: "Chats")
                loadedChats.saveAllObjects(type: "Chats", name: "Chats")
            }
            self.setForChat(uid: uid, fullname: fullname, username: username, imageToSet: imageToSet, userVC: userVC, friendVC: friendVC, feedVC: feedVC)
        }
        
        if friendVC != nil{
            self.setForChat(uid: uid, fullname: fullname, username: username, imageToSet: imageToSet, userVC: userVC, friendVC: friendVC, feedVC: feedVC)
        }
        
        if chatVC != nil{
            self.setForMessage(sameMsgIDs: sameMsgIDs, uid: uid, chatVC: chatVC, fullname: fullname, username: username, imageToSet: imageToSet)
        }
    }
    
    func setForChat(uid: String, fullname: String?, username: String?, imageToSet: Data, userVC: UserVC?, friendVC: FriendVC?, feedVC: FeedVC?){
        
        if let chats = userVC?.loadedchats ?? friendVC?.loadedchats ?? feedVC?.loadedchats{
            
            if let indices = self.indexPathsForVisibleRows{
                for index in indices{
                    if chats[index.row].uid == uid{
                        if let cell = self.cellForRow(at: index){

                            switch cell{
                            
                            case let c as ChatWithTextCell:
                                c.fullName.text = fullname
                                c.username.text = "@" + (username ?? "null")
                                c.userImage.image = UIImage(data: imageToSet)
                                c.removeUserLoadingAnimation()

                            case let c as ChatWithPictureCell:
                                
                                c.fullName.text = fullname
                                c.username.text = "@" + (username ?? "null")
                                c.userImage.image = UIImage(data: imageToSet)
                                c.removeUserLoadingAnimation()
                            default:
                                continue
                            }
                        }
                    }
                }
            }
        }
    }
    
    
    func setForMessage(sameMsgIDs: [TextMessage]?, uid: String, chatVC: ChatVC?, fullname: String?, username: String?, imageToSet: Data){
        
        
        if let indexes = self.indexPathsForVisibleRows{
            for index in indexes{
                if chatVC?.allMessages[index.section][index.row].uid == uid{
                    if let cell = self.cellForRow(at: index){
                        switch cell{
                        
                        case let c as PicMessageCell:
                            if c.nameLbl != nil{
                                c.nameLbl.text = fullname ?? username
                                c.removeLabelLoad()
                            }
                            if c.userImgView != nil{
                                c.userImgView.image = UIImage(data: imageToSet)
                                c.removeDpLoad()
                            }
                        case let c as TextMessageCell:
                            if c.nameLbl != nil{
                                c.nameLbl.text = fullname ?? username
                                c.removeLabelLoad()
                            }
                            if c.userImgView != nil{
                                c.userImgView.image = UIImage(data: imageToSet)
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




extension UITableViewCell{
    
    func removeUserLoadingAnimation(){
        if let c = self as? ChatWithPictureCell{
            c.skeletonView.stopAnimating()
            c.skeletonView.layer.mask = nil
        }
        else if let c = self as? ChatWithTextCell{
            c.skeletonView.stopAnimating()
            c.skeletonView.layer.mask = nil
        }
    }
    
    func removeLabelLoad(){
        if let c = self as? TextMessageCell{
            c.nameSkeletonView.stopAnimating()
            c.nameSkeletonView.layer.mask = nil
        }
        else if let c = self as? PicMessageCell{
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
    }
}

