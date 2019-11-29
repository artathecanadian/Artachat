//
//  SaveChatToDisk.swift
//  Artachat
//
//  Created by Artak on 2019-11-01.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation

extension Array{
    func saveClass(_ fileJSON: Data, name: String, type: String){
        
        if let folderName = type.determineFolder(){
            //print(folderName)
            
            do {
                try fileJSON.write(to: folderName.appendingPathComponent(name))
            } catch {
                
                print(error.localizedDescription)}
        }
    }
}



extension Array where Iterator.Element == GroupChat{
    
    func saveAllObjects(type: String, name: String) {
        let encoder = JSONEncoder()
        
        if let encoded = try? encoder.encode(self){
            self.saveClass(encoded, name: "Chats", type: type)
        }
    }
}
