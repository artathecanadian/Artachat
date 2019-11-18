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

        let cell = self.dequeueReusableCell(withIdentifier: "TextGroupChat", for: indexPath) as? ChatWithTextCell
        cell?.selectionStyle = .none
        guard let userLbl = cell?.username else {return cell!}
        guard let fullLbl = cell?.fullName else {return cell!}
        guard let dp = cell?.userImage else {return cell!}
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
        //SET CAPTION IF A CAPTION EXISTS IN chat ARRAY
        if user.chatCaption != nil{
            cell?.chatCaption.text = user.chatCaption
        }
        self.checkTimes(user: user, activeLbl: cell?.activeLbl, activeSymbl: cell?.activeSymbol, timestampLbl: cell?.timestampLbl, chatLocation: chatLocation)
        switch chatLocation{
        case let feed as FeedVC:
            feed.loadedchats[indexPath.row].index = indexPath.row
            self.checkAndDownloadUserInfoInFeed(feed: feed, friend: nil, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, picCell: nil, textCell: cell)
        case let userVC as UserVC:
            userVC.loadedchats[indexPath.row].index = indexPath.row
            self.checkAndDownloadUserInfoInProfile(userVC: userVC, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, textCell: cell, picCell: nil)
        case let friend as FriendVC:
            friend.loadedchats[indexPath.row].index = indexPath.row
            self.checkAndDownloadUserInfoInFeed(feed: nil, friend: friend, user: user, dp: dp, userLbl: userLbl, fullLbl: fullLbl, picCell: nil, textCell: cell)
        default:
            return cell!
        }
        return cell!
    }
}
