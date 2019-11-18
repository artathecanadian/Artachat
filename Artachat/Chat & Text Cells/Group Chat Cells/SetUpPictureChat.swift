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

        let cell = self.dequeueReusableCell(withIdentifier: "PictureGroupChat", for: indexPath) as? ChatWithPictureCell
        cell?.selectionStyle = .none
        guard let userLbl = cell?.username else {return cell!}
        guard let fullLbl = cell?.fullName else {return cell!}
        guard let dp = cell?.userImage else {return cell!}
        guard let picID = user.picID else{return cell!}
        guard let chatImg = cell?.chatPicture else{return cell!}
        guard let masks = cell?.maskingViews else {return cell!}
        if cell?.skeletonView.layer.mask == nil{
            cell?.skeletonView.setMaskingViews(masks)
            cell?.skeletonView.addLayers()
        }
        userLbl.text = nil
        dp.image = nil
        fullLbl.text = nil
        cell?.chatCaption.text = nil
        cell?.activeLbl.text = nil
        if user.chatCaption != nil{
            cell?.chatCaption.text = user.chatCaption
        }
        self.checkTimes(user: user, activeLbl: cell?.activeLbl, activeSymbl: cell?.activeSymbol, timestampLbl: cell?.timestampLbl, chatLocation: chatLocation)
        switch chatLocation{
        case let feed as FeedVC:
            feed.loadedchats[indexPath.row].index = indexPath.row
            self.checkAndDownloadChatImage(user: user, chatImg: chatImg, vc: feed, picID: picID, cell: cell, index: indexPath.row, type: "OtherChatsPictures")
            self.checkAndDownloadUserInfoInFeed(feed: feed, friend: nil, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, picCell: cell, textCell: nil)
        case let userVC as UserVC:
            userVC.loadedchats[indexPath.row].index = indexPath.row
            self.checkAndDownloadChatImage(user: user, chatImg: chatImg, vc: userVC, picID: picID, cell: cell, index: indexPath.row, type: "ChatsPictures")
            self.checkAndDownloadUserInfoInProfile(userVC: userVC, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, textCell: nil, picCell: cell)
        case let friendVC as FriendVC:
            friendVC.loadedchats[indexPath.row].index = indexPath.row
            self.checkAndDownloadChatImage(user: user, chatImg: chatImg, vc: friendVC, picID: picID, cell: cell, index: indexPath.row, type: "OtherChatsPictures")
            self.checkAndDownloadUserInfoInFeed(feed: nil, friend: friendVC, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, picCell: cell, textCell: nil)
        default:
            break
        }
        return cell!
    }
}
