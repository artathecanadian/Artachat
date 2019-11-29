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
    
    func checkAndDownloadUserInfoInFeed(feed: FeedVC?, user: GroupChat, dp: UIImageView, userLbl: UILabel, fullLbl: UILabel, picCell: ChatWithPictureCell?, textCell: ChatWithTextCell?){
        
        switch (user.fullName, user.username){
            
        case (.some, .some):
            
            if let imageFromCache = cache.imageFromCache(forKey: user.userImageID){
                dp.image = imageFromCache
                fullLbl.text = user.fullName
                userLbl.text = "@" + (user.username ?? "null")
                textCell?.removeLabelLoad()
                textCell?.removeDpLoad()
                
                picCell?.removeLabelLoad()
                picCell?.removeDpLoad()
            }
            else{
                fallthrough
            }
        default:
            switch feed?.loadedchats.contains(where: {$0.uid == user.uid}){
            case true:
                let cachedUserInfo = feed?.loadedchats.first(where: {$0.uid == user.uid && $0.username != nil})
                user.username = cachedUserInfo?.username
                user.fullName = cachedUserInfo?.fullName
                user.userImageID = cachedUserInfo?.userImageID
                if let fullName = cachedUserInfo?.fullName{
                    fullLbl.text = fullName
                    textCell?.removeLabelLoad()
                    picCell?.removeLabelLoad()
                }
                else{
                    fallthrough
                }
                if let username = cachedUserInfo?.username{
                    userLbl.text = "@" + (username)
                    textCell?.removeLabelLoad()
                    picCell?.removeLabelLoad()
                }
                else{
                    fallthrough
                }
                if let img = cache.imageFromCache(forKey: cachedUserInfo?.userImageID){
                    dp.image = img
                    textCell?.removeDpLoad()
                    picCell?.removeDpLoad()
                }
                else{
                    fallthrough
                }
            case false:
                
                if userLbl.text?.isEmpty ?? true && fullLbl.text?.isEmpty ?? true{
                    textCell?.nameSkeletonView.startAnimating()
                    picCell?.nameSkeletonView.startAnimating()
                }
                
                textCell?.dpSkeletonView.startAnimating()
                picCell?.dpSkeletonView.startAnimating()
                
                if !(feed?.downloadingProfiles.contains(user.uid) ?? false){
                    feed?.downloadCount += 1

                    feed?.downloadingProfiles.append(user.uid)

                    guard let downloader = feed?.downloader
                        else{return}
                    
                    beginDownloadingUserInfo(uid: user.uid, downloader: downloader, userVC: nil, feedVC: feed, friendVC: nil, chatVC: nil, section: 0)
                }
            case .none:
                break
            case .some(_):
                break
            }
        }
    }
    
    func checkAndDownloadUserInfoInProfile(userVC: UserVC?, friendVC: FriendVC?, user: GroupChat, dp: UIImageView, userLbl: UILabel, fullLbl: UILabel, textCell: ChatWithTextCell?, picCell: ChatWithPictureCell?, userInfo: UserInfo){
        
        if user.uid == userInfo.uid{
            dp.image = userInfo.dp
            userLbl.text = "@" + userInfo.username
            fullLbl.text = userInfo.fullName
            textCell?.removeLabelLoad()
            picCell?.removeLabelLoad()
            textCell?.removeDpLoad()
            picCell?.removeDpLoad()
        }
        else{
            switch cache.imageFromCache(forKey: user.picID){
            case let img:
                let username = user.username
                let fullname = user.fullName
                if username == nil || fullname == nil{
                    fallthrough
                }
                dp.image = img
                userLbl.text = "@" + (username ?? "null")
                fullLbl.text = fullname
                textCell?.removeLabelLoad()
                picCell?.removeLabelLoad()
                textCell?.removeDpLoad()
                picCell?.removeDpLoad()
            default:
                textCell?.nameSkeletonView.startAnimating()
                textCell?.dpSkeletonView.startAnimating()
                picCell?.nameSkeletonView.startAnimating()
                picCell?.dpSkeletonView.startAnimating()
                
                if !(userVC?.downloadingProfiles.contains(user.uid) ?? friendVC?.downloadingProfiles.contains(user.uid) ?? false){
                    userVC?.downloadingProfiles.append(user.uid)
                    friendVC?.downloadingProfiles.append(user.uid)

                    beginDownloadingUserInfo(uid: user.uid, downloader: userVC?.downloader ?? friendVC?.downloader, userVC: userVC, feedVC: nil, friendVC: nil, chatVC: nil, section: 0)
                }
            }
        }
    }
}
