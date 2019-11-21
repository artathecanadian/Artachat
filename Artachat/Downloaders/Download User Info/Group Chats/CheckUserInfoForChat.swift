//
//  DownloadUserInfoForChat.swift
//  Artachat
//
//  Created by Artak on 2019-11-01.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit
import FirebaseStorage
import FirebaseFirestore
import SDWebImage

extension UITableView{
    
    func checkAndDownloadUserInfoInFeed(feed: FeedVC?, friend: FriendVC?, user: GroupChat, dp: UIImageView, userLbl: UILabel, fullLbl: UILabel, picCell: ChatWithPictureCell?, textCell: ChatWithTextCell?){
        if user.fullName != nil && user.username != nil && user.userImage != nil{
            fullLbl.text = user.fullName
            userLbl.text = "@" + (user.username ?? "null")
            dp.image = UIImage(data: user.userImage!)
            textCell?.removeUserLoadingAnimation()
            picCell?.removeUserLoadingAnimation()
        }
        else{
            switch feed?.loadedchats.contains(where: {$0.uid == user.uid}) ?? friend?.loadedchats.contains(where: {$0.uid == user.uid}){
            case true:
                let cachedUserInfo = feed?.loadedchats.first(where: {$0.uid == user.uid && $0.username != nil}) ?? friend?.loadedchats.first(where: {$0.uid == user.uid && $0.username != nil})
                if let cachedUserImg = cachedUserInfo?.userImage{
                    user.username = cachedUserInfo?.username
                    user.userImage = cachedUserImg
                    user.fullName = cachedUserInfo?.fullName
                    user.userImageID = cachedUserInfo?.userImageID
                    dp.image = UIImage(data: cachedUserImg)
                    fullLbl.text = cachedUserInfo?.fullName
                    userLbl.text = "@" + (cachedUserInfo?.username ?? "null")
                    textCell?.removeUserLoadingAnimation()
                    picCell?.removeUserLoadingAnimation()
                }
                else{
                    if !user.fromCache{
                        fallthrough
                    }
                }
            case false:
                textCell?.skeletonView.startAnimating()
                picCell?.skeletonView.startAnimating()
                if !(feed?.downloadingProfiles.contains(user.uid) ?? friend?.downloadingProfiles.contains(user.uid) ?? false){
                    feed?.downloadCount += 1
                    //friend?.downloadCount += 1

                    feed?.downloadingProfiles.append(user.uid)
                    friend?.downloadingProfiles.append(user.uid)

                    guard let downloader = feed?.downloader ?? friend?.downloader
                        else{return}
                    self.beginDownloadingUserInfo(uid: user.uid, downloader: downloader, userVC: nil, feedVC: feed, friendVC: friend, chatVC: nil, section: 0)
                }
            case .none:
                break
            case .some(_):
                break
            }
        }
    }
    
    func checkAndDownloadUserInfoInProfile(userVC: UserVC, user: GroupChat, dp: UIImageView, userLbl: UILabel, fullLbl: UILabel, textCell: ChatWithTextCell?, picCell: ChatWithPictureCell?){
        switch user.userImage{
        case .some:
            let username = user.username
            let fullname = user.fullName
            if username == nil || fullname == nil{
                fallthrough
            }
            dp.image = UIImage(data: user.userImage!)
            userLbl.text = "@" + (username ?? "null")
            fullLbl.text = fullname
            textCell?.removeUserLoadingAnimation()
            picCell?.removeUserLoadingAnimation()
        default:
            textCell?.skeletonView.startAnimating()
            picCell?.skeletonView.startAnimating()
            if !userVC.downloadingProfiles.contains(user.uid){
                userVC.downloadingProfiles.append(user.uid)
                self.beginDownloadingUserInfo(uid: user.uid, downloader: userVC.downloader, userVC: userVC, feedVC: nil, friendVC: nil, chatVC: nil, section: 0)
            }
        }
    }
}
