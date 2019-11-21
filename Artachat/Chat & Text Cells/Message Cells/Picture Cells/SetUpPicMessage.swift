//
//  SetUpPicMessage.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-15.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit

extension UITableView{
    
    func setPicMessage(indexPath: IndexPath, textMsg: TextMessage, chatVC: ChatVC) -> PicMessageCell{
        
        var identifier: String!
        if textMsg.uid == userInfo.uid{
            identifier = "userpicmsg"
        }
        else{
            identifier = "picmsg"
        }
        let cell = self.dequeueReusableCell(withIdentifier: identifier, for: indexPath) as? PicMessageCell
        
        let userImgView = cell?.userImgView
        let nameLbl = cell?.nameLbl
        guard let textImgView = cell?.textImgView else{return cell!}
        
        let nameMasks = cell?.nameMaskingViews

        if cell?.nameSkeletonView != nil{
            if cell?.nameSkeletonView.layer.mask == nil{
                cell?.nameSkeletonView.setMaskingViews(nameMasks!)
                cell?.nameSkeletonView.addLayers()
            }
        }
        
        let dpMasks = cell?.dpMaskingViews
        
        if cell?.dpSkeletonView != nil{
            if cell?.dpSkeletonView.layer.mask == nil{
                cell?.dpSkeletonView.setMaskingViews(dpMasks!)
                cell?.dpSkeletonView.addLayers()
            }
        }
        
        textImgView.image = nil
        nameLbl?.text = nil
        userImgView?.image = nil
        
        if identifier == "picmsg"{
            self.checkAndDownloadUserInfoForTextMsg(textMsg: textMsg, nameLbl: nameLbl!, dp: userImgView!, messages: chatVC.allMessages, chatVC: chatVC, cell: cell, index: indexPath.row, section: indexPath.section)
        }
        
        self.checkAndDownloadMessageImage(msgInfo: textMsg, chatVC: chatVC, cell: cell, index: indexPath.row)
        
        return cell!
    }
}
