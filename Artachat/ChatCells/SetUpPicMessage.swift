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
        
        if cell?.skeletonView != nil{
            if cell?.skeletonView.layer.mask == nil{
                if let masks = cell?.maskingViews{
                    cell?.skeletonView.setMaskingViews(masks)
                    cell?.skeletonView.addLayers()
                }
            }
        }
        
        textImgView.image = nil
        nameLbl?.text = nil
        userImgView?.image = nil
        
        if identifier == "picmsg"{
            self.checkAndDownloadUserInfoForTextMsg(textMsg: textMsg, nameLbl: nameLbl!, dp: userImgView!, messages: chatVC.messages, chatVC: chatVC, cell: cell)
        }
        
        self.checkAndDownloadMessageImage(msgInfo: textMsg, chatVC: chatVC, cell: cell, index: indexPath.row)
        
        return cell!
    }
}
