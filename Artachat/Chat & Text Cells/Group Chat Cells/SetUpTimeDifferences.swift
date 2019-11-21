//
//  SetUpTimeDifferences.swift
//  Artachat
//
//  Created by Artak on 2019-11-01.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit
import SDWebImage

extension UITableView{
    
    func checkTimes(user: GroupChat, activeLbl: UILabel?, activeSymbl: UIView?, timestampLbl: UILabel?, chatLocation: UIViewController){
        if user.activeTime != nil{
            activeLbl?.text = user.activeTime
        }
        user.activeTimeDiff = setTimeDifference(user: user, timeToUse: user.activeTime, type: "active", vc: chatLocation)
        if user.activeTimeDiff == "Active now"{
           activeLbl?.text = "\(user.activeTimeDiff!)"
           activeSymbl?.backgroundColor = UIColor(named: "ActiveColor")
        }
        else{
           activeLbl?.text = "Active \(user.activeTimeDiff!) ago"
           activeSymbl?.backgroundColor = UIColor.systemFill
        }
        user.timestampDiff = setTimeDifference(user: user, timeToUse: user.timestamp, type: "timestamp", vc: chatLocation)
        timestampLbl?.text = "Created \(user.timestampDiff!) ago"
    }

    func setTimeDifference(user: GroupChat, timeToUse: String?, type: String, vc: UIViewController) -> String{
        
        
        switch type{
        case "active":
            switch user.activeTimeDiff{
            case .some:
                  return user.activeTimeDiff
            default:
                break
            }
        case "timestamp":
            print("")
            switch user.timestampDiff{
            case .some:
                  return user.timestampDiff
            default:
                break
            }
        default:
            break
        }
        guard let time = timeToUse
        else{
            return ""
        }
        guard let date = vc.currentDate(asString: false, dateToUse: time, toFirestoreFormat: false).1
        else{
            return ""
        }
        guard let currentDate = vc.currentDate(asString: false, dateToUse: Date(), toFirestoreFormat: false).1
        else{
            return ""
        }
        let requestedComponent: Set<Calendar.Component> = [.year, .month, .weekOfYear, .day, .hour, .minute, .second]
        let timeDifference = userCalendar.dateComponents(requestedComponent, from: date, to: currentDate)
        var timeDiffList: [[String : Int]]? = [[String : Int]]()
        timeDiffList?.append(["Num" : timeDifference.year ?? 0, "index" : 0])
        timeDiffList?.append(["Num" : timeDifference.month ?? 0, "index" : 1])
        timeDiffList?.append(["Num" : timeDifference.weekOfYear ?? 0, "index" : 2])
        timeDiffList?.append(["Num" : timeDifference.day ?? 0, "index" : 3])
        timeDiffList?.append(["Num" : timeDifference.hour ?? 0, "index" : 4])
        timeDiffList?.append(["Num" : timeDifference.minute ?? 0, "index" : 5])
        timeDiffList?.append(["Num" : timeDifference.second ?? 0, "index" : 6])
        guard let topDict = timeDiffList?.filter({$0["Num"] != 0}).first
        else{
            return ""
        }
        guard let index = topDict["index"]
        else{
            return ""
        }
        guard let displayUnitCount = topDict["Num"]
        else{
            return ""
        }
        var pluralLetter = ""
        let displayUnit = dateUnits[index]
        switch (type, displayUnit){
        case ("active", "second"):
            return "Active now"
        case ("active", "minute"):
            if displayUnitCount < 5 && displayUnitCount > 0{
               return "Active now"
            }
            else{
                fallthrough
            }
        default:
            if displayUnitCount > 1{
                pluralLetter = "s"
            }
            let timeDiff = "\(displayUnitCount) \(displayUnit)\(pluralLetter)"
            timeDiffList = nil
            return timeDiff
        }
    }
}
