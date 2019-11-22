//
//  SavePIcturesToDisk.swift
//  Artachat
//
//  Created by Artak on 2019-11-01.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit

extension Data{
    
    func checkDirectory(_ name: String, type: String, completed: @escaping DownloadComplete){
        
        if let dataPath = type.determineFolder(){
            if self.saveImage(name, dataPath: dataPath){
                completed()
            }
        }
    }
    
    func saveImage(_ name: String, dataPath: URL) -> Bool{
        
        do {
            let imageURL = dataPath.appendingPathComponent(name)
            try self.write(to: imageURL)
            return true
        } catch {
            print(error)
            
            return false
        }
    }
}


extension String{
    
    
    
    func determineFolder() -> URL?{
        
        var  folder = String()
        if self == "UserDP"{
            folder = self
        }
        else if self == "Chats"{
            folder = self
        }
        else if self == "ChatsPictures"{
            folder = "Chats/Pictures"
        }
        else if self == "FeedChats"{
            folder = "CachedFeedChats"
        }
        else if self == "OtherChatsPictures"{
            folder = "CachedFeedChats/Pictures"
        }
        else{
            return nil
        }
        let paths = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true)
        guard let documentsDirectory = paths.first
            else {
                
                return nil}
        let docURL = URL(fileURLWithPath: documentsDirectory)
        let dataPath = docURL.appendingPathComponent(folder)
        if !FileManager.default.fileExists(atPath: dataPath.relativePath) {
            do{
                try FileManager.default.createDirectory(atPath: dataPath.relativePath, withIntermediateDirectories: true, attributes: nil)
                return dataPath
            } catch {
                
                print(error.localizedDescription);
                
                return nil
            }
        }
        else{
            return dataPath
        }
    }
}
