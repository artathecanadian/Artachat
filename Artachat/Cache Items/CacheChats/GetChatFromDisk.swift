//
//  GetChatFromDisk.swift
//  Artachat
//
//  Created by Artak on 2019-11-01.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit

extension Array where Iterator.Element == GroupChat{
    
    mutating func checkAndLoadChats(vc: UIViewController, type: String, with completed: @escaping (Int?) -> ()){
            
        let diskLoadedchats = self.getAllObjects(type: type, name: "Chats")
        switch diskLoadedchats{
            
        case .some:
            
            let count = diskLoadedchats?.count
            
            var imgType: String? = String()
            if type == "FeedChats"{
                imgType = "OtherChatsPictures"
            }
            else if type == "Chats"{
                imgType = "ChatsPictures"
            }

            for chat in diskLoadedchats!{
                
                
                switch chat.isPic{
                    
                case true:
                    
                    guard let picID = chat.picID else{fallthrough}
                    if let imgData = vc.loadImage(withName: picID, type: imgType ?? "")?.jpegData(compressionQuality: 1.0){
                        
                        let gc = GroupChat(uid: chat.uid, isPic: chat.isPic, picID: chat.picID, chatCaption: chat.chatCaption, fullName: chat.fullName, username: chat.username, imageData: imgData, userImage: chat.userImage, chatID: chat.chatID, userImageID: chat.userImageID, timestamp: chat.timestamp, isActive: chat.isActive, index: chat.index, activeTime: chat.activeTime, activeTimeDiff: chat.activeTimeDiff,  timestampDiff: chat.timestampDiff, fromCache: true, imageHeight: chat.imageHeight, isPortrait: nil)

                        self.append(gc)
                        gc.imageData = imgData
                        completed(count)
                        
                    }
                    else{
                        
                        fallthrough
                    }
                    
                case false:
                    
                    self.append(GroupChat(uid: chat.uid, isPic: chat.isPic, picID: chat.picID, chatCaption: chat.chatCaption, fullName: chat.fullName, username: chat.username, imageData: chat.imageData, userImage: chat.userImage, chatID: chat.chatID, userImageID: chat.userImageID, timestamp: chat.timestamp, isActive: chat.isActive, index: chat.index, activeTime: chat.activeTime, activeTimeDiff: chat.activeTimeDiff,  timestampDiff: chat.timestampDiff, fromCache: true, imageHeight: chat.imageHeight, isPortrait: chat.isPortrait))
                    completed(count)

                }
            }
        case .none:
            completed(nil)
        }
    }
    
    func getAllObjects(type: String, name: String) -> [GroupChat]? {
        if let objects = self.loadClass(withName: name, type: type) {
            let decoder = JSONDecoder()
            if let objectsDecoded = try? decoder.decode(Array.self, from: objects) as [GroupChat] {
                return objectsDecoded
            } else {
                return nil
            }
        } else {
            return nil
        }
    }
}

extension Array{
    
    func loadClass(withName name: String, type: String) -> Data? {
        
        if let url = type.determineFolder()?.appendingPathComponent(name){
            do{
                let data = try Data(contentsOf: url)
                return data
            }catch{print(error.localizedDescription)}
            return nil
        }
        else{
            return nil
        }
    }
}

