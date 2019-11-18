//
//  SetUpTextMessage.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-15.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit

extension UITableView{
    
    func setTextMessage(indexPath: IndexPath, textMsg: TextMessage, chatVC: ChatVC) -> TextMessageCell{
        
        var identifier: String!
        if textMsg.uid == userInfo.uid{
            identifier = "usertextmsg"
        }
        else{
            identifier = "textmsg"
        }
        
        let cell = self.dequeueReusableCell(withIdentifier: identifier, for: indexPath) as? TextMessageCell
        let userImgView = cell?.userImgView
        let nameLbl = cell?.nameLbl
        guard let textMsgView = cell?.textMsgView else{
            
            return cell!}
        let masks = cell?.maskingViews
        
        if cell?.skeletonView != nil{
            if cell?.skeletonView.layer.mask == nil{
                cell?.skeletonView.setMaskingViews(masks!)
                cell?.skeletonView.addLayers()
            }
        }
        
        textMsgView.text = nil
        nameLbl?.text = nil
        userImgView?.image = nil
        
        cell?.textMsgView.text = textMsg.message
        cell?.setNeedsUpdateConstraints()
        cell?.updateConstraintsIfNeeded()
        
        if identifier == "textmsg"{
            self.checkAndDownloadUserInfoForTextMsg(textMsg: textMsg, nameLbl: nameLbl!, dp: userImgView!, messages: chatVC.messages, chatVC: chatVC, cell: cell)
        }
        return cell!
    }
}
