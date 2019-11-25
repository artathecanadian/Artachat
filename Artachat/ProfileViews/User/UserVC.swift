//
//  UserVC.swift
//  Artachat
//
//  Created by Artak on 2019-10-23.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import UIKit
import FirebaseFirestore
import FirebaseStorage
import FirebaseUI
import AudioToolbox
import AVFoundation

let userInfo = UserInfo()

class UserVC: UITableViewController {
    
    var loadedchats = [GroupChat]()
    var isLoading = Bool()
    let uid = UserDefaults.standard.string(forKey: "USER")
    var downloader: SDWebImageDownloader? = SDWebImageDownloader.init(config: SDWebImageDownloaderConfig.default)

    var tokens = [String]()
        

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        //IF THE chat IS AN IMAGE-STYLE chat
        let user = self.loadedchats[indexPath.row]
        if user.isPic{
            let cell = tableView.setPictureCell(indexPath: indexPath, user: user, chatLocation: self)
            return cell
        }
            // THE chat IS A TEXT STYLE chat
        else{
            let cell = tableView.setTextCell(indexPath: indexPath, user: user, chatLocation: self)
            return cell
        }
    }
    

    var downloadingProfiles = [String]()
    var header: ProfileHeaderView?
    
    
    @objc func refresh(_ sender: BouncingTitleRefreshControl){
        
        if !isLoading{
            
            isLoading = true
            if sender.isRefreshing{
                sender.animateRefresh()
            }
            if downloader == nil{
                downloader = SDWebImageDownloader.init(config: SDWebImageDownloaderConfig.default)
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.downloader?.cancelAllDownloads()
                self.tableView.downloadUserInfo(uid: userInfo.uid, downloadingPersonalDP: true, downloader: self.downloader, userInfo: userInfo, completed: { fullName, username, dpID, notifID, bio, data in
                    
                    if let data = data{
                        userInfo.username.removeAll()
                        userInfo.fullName.removeAll()
                        userInfo.bio.removeAll()
                        userInfo.notifID.removeAll()
                        if dpID != userInfo.dpID{
                            userInfo.dpID.removeAll()
                        }
                        self.header?.setUpInfo(username: username, fullname: fullName, bio: bio, notifID: notifID, dpUID: dpID, data: data, actionBtnTitle: "Edit Profile")
                        
                        self.setUserInfo(username: username, fullname: fullName, data: data, bio: bio, notifID: notifID, dpUID: dpID)
                    }
                    
                    self.downloadChats(){
                        self.isLoading = false
                        if sender.isRefreshing{
                            sender.endRefreshing()
                        }
                    }
                })
            }
        }
    }
    
    func downloadChats(completed: @escaping DownloadComplete){
        self.getChats(fromInterval: "") { hasDiffchats, snapDocs in
            completed()
            if hasDiffchats ?? false{
                self.currentchatsJSON = snapDocs
                self.loadedchats.removeAll()
                self.cellHeights.removeAll()
                self.tableView.reloadData()
            }
            else{
                for i in 0..<self.loadedchats.count{
                    self.loadedchats[i].activeTimeDiff = nil
                    self.loadedchats[i].fromCache = false
                    self.tableView.performBatchUpdates({
                        self.tableView.reloadRows(at: [IndexPath(row: i, section: 0)], with: .automatic)
                    }, completion: { completed in
                        if completed{
                            if i == self.loadedchats.count - 1{}
                        }
                    })
                }
            }
        }
    }
    
    
    
    
    @IBAction func unwindToFeed(segue:  UIStoryboardSegue) {
        
    }
    
    override func viewDidLayoutSubviews() {
        
        
    }
    
    
 
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        //tableView.allowsSelection = false

        let refresher = BouncingTitleRefreshControl(title: "artachat")
        refresher.addTarget(self, action: #selector(self.refresh(_:)), for: UIControl.Event.valueChanged)
        
        tableView.register(UINib(nibName: "ChatWithPictureCell", bundle: nil), forCellReuseIdentifier: "PictureGroupChat")
        tableView.register(UINib(nibName: "ChatWithTextCell", bundle: nil), forCellReuseIdentifier: "TextGroupChat")
        
        self.header = self.tableView.loadUserHeaderFromNib()
        
        self.tableView.addSubview(refresher)

        if let imageData = (userInfo.dp)?.jpegData(compressionQuality: 1.0){
            self.header?.setUpInfo(username: userInfo.username, fullname: userInfo.fullName, bio: userInfo.bio, notifID: userInfo.notifID, dpUID: nil, data: imageData, actionBtnTitle: "Edit Profile")
        }
     
        self.loadedchats.checkAndLoadChats(vc: self, type: "Chats") { _ in
            DispatchQueue.main.async {
                if self.loadedchats.isEmpty{
                    self.refresh(refresher)
                }
            }
        }
        if self.navigationController?.viewControllers.first == self{
                //Clicked on profile button
            self.navigationController?.navigationBar.layer.shadowColor = nil
            self.navigationController?.navigationBar.setBackgroundImage(UIImage(), for: UIBarMetrics.default)
            self.navigationController?.navigationBar.shadowImage = UIImage()
            self.navigationItem.setRightBarButton(self.downBtn, animated: true)
        }
        else{
            //From Search
            
        }
    }
    
    override func viewDidAppear(_ animated: Bool) {
        
        if self.navigationController?.viewControllers.first == self{
                //Clicked on profile button
            
            UIView.animate(withDuration: 0.2, animations: {
                (self.downBtn?.customView?.subviews.first as? UIButton)?.transform = CGAffineTransform(scaleX: 1, y: -1)
            })
        }
    }
    
    lazy var downBtn: UIBarButtonItem? = {
        
        guard let navigationBar = self.navigationController?.navigationBar else { return nil }

        let heightToSet = navigationBar.frame.height - 5

        let view = UIView(frame: CGRect(x: 0, y: 0, width: heightToSet + 10, height: heightToSet))
        
        let button = UIButton(frame: CGRect(x: 0, y: 0, width: heightToSet + 10, height: heightToSet))

        view.addSubview(button)
        button.center = view.center
        
        button.addTarget(self, action: #selector(backToFeed(_:)), for: .touchUpInside)
        button.setImage(UIImage(systemName: "chevron.up"), for: .normal)
        let configuration = UIImage.SymbolConfiguration.init(pointSize: 17, weight: UIImage.SymbolWeight.black, scale: UIImage.SymbolScale.large)
        button.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        
        return UIBarButtonItem(customView: view)
        
    }()
    
    @objc func backToFeed(_ sender: UIButton){
        
        self.performSegue(withIdentifier: "ToFeed", sender: nil)
    }
    
    override func viewDidDisappear(_ animated: Bool) {
        downloader?.invalidateSessionAndCancel(true)
        downloader = nil
    }

    override func viewWillAppear(_ animated: Bool) {
        if downloader == nil{
            downloader = SDWebImageDownloader.init(config: SDWebImageDownloaderConfig.default)
        }
    }
    
   
    
    
    
    
    override func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        
        if tableView.contentOffset.y >= (tableView.contentSize.height - tableView.frame.size.height){
            print("fromScroll")
            if let last = self.loadedchats.last{
                if let interval = last.timestamp{
                    if !self.isLoading{
                        self.isLoading = true
                        self.getChats(fromInterval: interval){_,_ in
                             self.isLoading = false
                            if self.refreshControl?.isRefreshing ?? true{
                                self.refreshControl?.endRefreshing()
                            }
                        }
                    }
                }
            }
        }
    }
    
    var currentchatsJSON: [DocumentSnapshot]? = [DocumentSnapshot]()

    
    func getChats(fromInterval: String, completed: @escaping (Bool?, [DocumentSnapshot]?) -> ()){
        
        
        /*
         QUERY COMMENTS:
         - ORDERING THE "Timestamp" VALUE BY THE EARLIEST TIME
         - STARTING FROM THE LOCAL \(fromInterval) VAR
         - RETRIEVING DOCUMENT SNAPSHOTS IN THE \(snapDocuments) VAR
         - IF THERE IS AN ERROR, IT WILL BE IN THE \(err) VAR
         - A COMMENT WILL EITHER BE A PICTURE OR TEXT, NOT BOTH
         */
        guard let searchDate = currentDate(asString: true, dateToUse: Date(), toFirestoreFormat: true).0 else{return}
        var query: Query! = nil
        //REMOVE LATER
        //
        if fromInterval == ""{
            query = Firestore.firestore().collection("Users").document(userInfo.uid).collection("Chats").whereField("Timestamp", isLessThanOrEqualTo: searchDate).limit(to: 8).order(by: "Timestamp", descending: true)
        }
        else{
            query = Firestore.firestore().collection("Users").document(userInfo.uid).collection("Chats").whereField("Timestamp", isLessThan: fromInterval).limit(to: 8).order(by: "Timestamp", descending: true)
        }
        query.getDocuments(completion: { (snapDocuments, err) in
            if let err = err {
                print("Error getting documents: \(err)")
                
                completed(false, nil)
                return
            }
            else if snapDocuments?.isEmpty ?? true{
                completed(false, nil)
            }
            else {
                
                switch fromInterval{
                case "":
                    if self.currentchatsJSON == snapDocuments?.documents{
                        completed(false, nil)
                        return
                    }
                    else{
                        fallthrough
                    }
                default:
                    guard let snaps = snapDocuments?.documents else {return}
                    completed(true, snaps)
                    for (index, snap) in snaps.enumerated(){ // LOADED DOCUMENTS FROM \(snapDocuments)
                        if !self.loadedchats.contains(where: {$0.chatID == snap.documentID}){
                            let timestamp = snap["Timestamp"] as? String
                            let isPic = snap["Picture"] as? Bool
                            let activeTime = snap["Active"] as? String
                            let uid = snap["UID"] as! String
                            let caption = snap["Caption"] as? String
                            let imageHeight = snap["Image Height"] as? CGFloat
                            let imageWidth = snap["Image Width"] as? CGFloat

                            var localImageHeight: CGFloat?
                            
                            if (imageWidth ?? 0) > self.view.frame.width{
                                let aspectDifference = self.view.frame.width / (imageWidth ?? 0)
                                localImageHeight = (imageHeight ?? 0) * aspectDifference
                            }
                                
                            else if (imageWidth ?? 0) < self.view.frame.width{
                                let aspectDifference = (imageWidth ?? 0) / self.view.frame.width
                                localImageHeight = (imageHeight ?? 0) * aspectDifference
                            }
                            
                            switch caption{
                                
                            case .some:
                                if isPic == false{
                                    self.loadedchats.append(GroupChat(uid: uid, isPic: false, picID: nil, chatCaption: caption, fullName: nil, username: nil, imageData: nil, userImage: nil, chatID: snap.documentID, userImageID: nil, timestamp: timestamp, isActive: false, index: index, activeTime: activeTime, activeTimeDiff: nil, timestampDiff: nil, fromCache: false, imageHeight: nil, isPortrait: nil))
                                }
                                else{
                                   fallthrough
                                }
                            case .none:
                                self.loadedchats.append(GroupChat(uid: userInfo.uid, isPic: true, picID: snap.documentID, chatCaption: caption, fullName: nil, username: nil, imageData: nil, userImage: nil, chatID: snap.documentID, userImageID: nil, timestamp: timestamp, isActive: false, index: index, activeTime: activeTime, activeTimeDiff: nil,  timestampDiff: nil, fromCache: false, imageHeight: localImageHeight, isPortrait: imageWidth?.isLess(than: imageHeight ?? 0)))
                            }

                                
                            
                            self.tableView.performBatchUpdates({
                                self.tableView.insertRows(at: [IndexPath(row: self.loadedchats.count - 1, section: 0)], with: .automatic)
                            }, completion: { finished in
                                if finished{
                                 
                                }
                            })
                        }
                    }
                }
            }
        })
        
    }
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return self.loadedchats.count
    }
    
    
    var cellHeights: [IndexPath: CGFloat] = [:]
    
    ///* Dynamic Cell Sizing *///
    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        ///For every cell, retrieve the height value and store it in the dictionary
        cellHeights[indexPath] = cell.frame.size.height
    }
    
    override func tableView(_ tableView: UITableView, estimatedHeightForRowAt indexPath: IndexPath) -> CGFloat {
        return cellHeights[indexPath] ?? 100
    }
    

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
        chatToOpen = self.loadedchats[indexPath.row]
        
        self.performSegue(withIdentifier: "ToChat", sender: nil)
        
    }
    
    var chatToOpen = GroupChat()
    
    // MARK: - Navigation
    
    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        
        
        if let chatVC = segue.destination as? ChatVC{
            chatVC.chatInfo = chatToOpen
        }
 
    }
}

extension UIViewController{
    
    func setUserInfo(username: String?, fullname: String?, data: Data, bio: String?, notifID: String?, dpUID: String?){
        if let usernameToSet = username{
            UserDefaults.standard.set(usernameToSet, forKey: "USERNAME")
            userInfo.username = usernameToSet
        }
        if let fullnameToSet = fullname{
            UserDefaults.standard.set(fullnameToSet, forKey: "FULLNAME")
            userInfo.fullName = fullnameToSet
        }
        if let bioToSet = bio{
            UserDefaults.standard.set(bioToSet, forKey: "BIO")
            userInfo.bio = bioToSet
        }
        if let dpIDToSet = dpUID{
            UserDefaults.standard.set(dpIDToSet, forKey: "DP_ID")
            userInfo.dpID = dpIDToSet
        }
        if let notifIDToSet = notifID{
            UserDefaults.standard.set(notifIDToSet, forKey: "NOTIF_ID")
            userInfo.notifID = notifIDToSet
        }
        data.checkDirectory("PROFILE_PICTURE", type: "UserDP"){
            userInfo.dp = UIImage(data: data)!
        }
    }
}



