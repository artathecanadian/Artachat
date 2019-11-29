//
//  SetUpPictureChat.swift
//  Artachat
//
//  Created by Artak on 2019-11-01.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit
import SDWebImage


extension UITableView{
    func setPictureCell(indexPath: IndexPath, user: GroupChat, chatLocation: UIViewController) -> ChatWithPictureCell{

        let cell = dequeueReusableCell(withIdentifier: "PictureGroupChat", for: indexPath) as? ChatWithPictureCell
        
        //return cell!
        
        cell?.selectionStyle = .none
        guard let userLbl = cell?.username else {return cell!}
        guard let fullLbl = cell?.fullName else {return cell!}
        guard let dp = cell?.userImage else {return cell!}
        guard let picID = user.picID else{return cell!}
        
        guard let nameMasks = cell?.nameMaskingViews else {return cell!}
        guard let dpMasks = cell?.dpMaskingViews else {return cell!}

        if cell?.nameSkeletonView.layer.mask == nil{
            cell?.nameSkeletonView.setMaskingViews(nameMasks)
            cell?.nameSkeletonView.addLayers()
        }
        if cell?.dpSkeletonView.layer.mask == nil{
            cell?.dpSkeletonView.setMaskingViews(dpMasks)
            cell?.dpSkeletonView.addLayers()
        }
        userLbl.text = nil
        dp.image = nil
        fullLbl.text = nil
        cell?.chatCaption.text = nil
        cell?.activeLbl.text = nil
        cell?.chatPicture.image = nil
        if user.chatCaption != nil{
            cell?.chatCaption.text = user.chatCaption
        }
        checkTimes(user: user, activeLbl: cell?.activeLbl, activeSymbl: cell?.activeSymbol, timestampLbl: cell?.timestampLbl, chatLocation: chatLocation)
        switch chatLocation{
        case let feed as FeedVC:
            feed.loadedchats[indexPath.row].index = indexPath.row
            checkAndDownloadChatImage(user: user, vc: feed, picID: picID, cell: cell, index: indexPath.row, type: "OtherChatsPictures")
            checkAndDownloadUserInfoInFeed(feed: feed, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, picCell: cell, textCell: nil)
        case let userVC as UserVC:
            userVC.loadedchats[indexPath.row].index = indexPath.row
            checkAndDownloadChatImage(user: user, vc: userVC, picID: picID, cell: cell, index: indexPath.row, type: "ChatsPictures")
            checkAndDownloadUserInfoInProfile(userVC: userVC, friendVC: nil, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, textCell: nil, picCell: cell, userInfo: userInfo)
        case let friendVC as FriendVC:
            friendVC.loadedchats[indexPath.row].index = indexPath.row
            checkAndDownloadChatImage(user: user, vc: friendVC, picID: picID, cell: cell, index: indexPath.row, type: nil)
            checkAndDownloadUserInfoInProfile(userVC: nil, friendVC: friendVC, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, textCell: nil, picCell: cell, userInfo: friendVC.friendInfo)
        default:
            break
        }
        return cell!
    }
}
