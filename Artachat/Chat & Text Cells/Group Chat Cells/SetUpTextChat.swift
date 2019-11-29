//
//  SetUpTextChat.swift
//  Artachat
//
//  Created by Artak on 2019-11-01.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit
import SDWebImage

extension UITableView{
    func setTextCell(indexPath: IndexPath, user: GroupChat, chatLocation: UIViewController) -> ChatWithTextCell{

        let cell = dequeueReusableCell(withIdentifier: "TextGroupChat", for: indexPath) as? ChatWithTextCell
        

        cell?.selectionStyle = .none
        guard let userLbl = cell?.username else {return cell!}
        guard let fullLbl = cell?.fullName else {return cell!}
        guard let dp = cell?.userImage else {return cell!}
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
        //SET CAPTION IF A CAPTION EXISTS IN chat ARRAY
        if user.chatCaption != nil{
            cell?.chatCaption.text = user.chatCaption
        }
        checkTimes(user: user, activeLbl: cell?.activeLbl, activeSymbl: cell?.activeSymbol, timestampLbl: cell?.timestampLbl, chatLocation: chatLocation)
        switch chatLocation{
        case let feed as FeedVC:
            feed.loadedchats[indexPath.row].index = indexPath.row
            checkAndDownloadUserInfoInFeed(feed: feed, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, picCell: nil, textCell: cell)
        case let userVC as UserVC:
            userVC.loadedchats[indexPath.row].index = indexPath.row
            checkAndDownloadUserInfoInProfile(userVC: userVC, friendVC: nil, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, textCell: cell, picCell: nil, userInfo: userInfo)
        case let friend as FriendVC:
            friend.loadedchats[indexPath.row].index = indexPath.row
            checkAndDownloadUserInfoInProfile(userVC: nil, friendVC: friend, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, textCell: cell, picCell: nil, userInfo: friend.friendInfo)
        default:
            return cell!
        }
        return cell!
    }
}
