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
import SDWebImage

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
                self.tableView.downloadUserInfo(uid: userInfo.uid, userVC: self, feedVC: nil, downloadingPersonalDP: true, downloader: self.downloader, userInfo: userInfo, completed: {[weak self] fullName, username, dpID, notifID, bio, image in
                    
                    if image != nil{
                        userInfo.dp = nil
                        SDImageCache.shared.removeImageFromDisk(forKey: userInfo.dpID)
                        if dpID != userInfo.dpID{
                            userInfo.dpID.removeAll()
                        }
                    }
                    if username != nil{
                        userInfo.username.removeAll()
                        userInfo.fullName.removeAll()
                        userInfo.bio.removeAll()
                        userInfo.notifID.removeAll()
                        
                        self?.header?.setUpInfo(username: username, fullname: fullName, bio: bio, notifID: notifID, dpUID: dpID, image: image, actionBtnTitle: "Edit Profile")
                        self?.setUserInfo(username: username, fullname: fullName, image: image, bio: bio, notifID: notifID, dpUID: dpID)
                        
                        for chat in self?.loadedchats ?? []{
                            if chat.uid == userInfo.uid{
                                chat.username = userInfo.username
                                chat.fullName = userInfo.fullName
                                chat.userImageID = dpID
                            }
                        }
                        self?.tableView.performBatchUpdates({
                            self?.tableView.reloadRows(at: self?.tableView.indexPathsForVisibleRows ?? [], with: .none)
                        }, completion: nil)
                    }
                })
                self.downloadChats(){[weak self] in
                    self?.isLoading = false
                    if sender.isRefreshing{
                        sender.endRefreshing()
                    }
                }
            }
        }
    }
    
    func downloadChats(completed: @escaping () -> ()){
        self.getChats(fromInterval: "") {[weak self] hasDiffchats, snapDocs in
            
            completed()
            if hasDiffchats ?? false{
                self?.currentchatsJSON = snapDocs
                self?.loadedchats.removeAll()
                self?.cellHeights.removeAll()
                self?.tableView.reloadData()
            }
            else{
                for i in 0..<(self?.loadedchats.count ?? 0){
                    self?.loadedchats[i].activeTimeDiff = nil
                    self?.loadedchats[i].fromCache = false
                }
                DispatchQueue.main.async { [weak self] in
                    self?.tableView.reloadData()
                }
            }
        }
    }
    
    
    deinit {
        print("going")
        //SDImageCache.shared.clear(with: .all, completion: nil)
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
        self.header?.actionBtn.addTarget(self, action: #selector(self.editProfile(_:)), for: .touchUpInside)
        if let image = userInfo.dp{
            self.header?.setUpInfo(username: userInfo.username, fullname: userInfo.fullName, bio: userInfo.bio, notifID: userInfo.notifID, dpUID: nil, image: image, actionBtnTitle: "Edit Profile")
        }
        self.tableView.addSubview(refresher)

        
     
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
            self.navigationController?.navigationBar.setBackgroundImage(UIImage.init(), for: UIBarMetrics.default)
            self.navigationController?.navigationBar.shadowImage = UIImage.init()
            self.navigationItem.setRightBarButton(self.downBtn, animated: true)
        }
        else{
            //From Search
            
        }
    }
    
    
    @objc func editProfile(_ sender: UIButton){
        self.performSegue(withIdentifier: "editProfile", sender: nil)
    }
    
    
    @IBAction func unwindToUser(segue:  UIStoryboardSegue) {
        if let image = userInfo.dp{
            
            self.header?.setUpInfo(username: userInfo.username, fullname: userInfo.fullName, bio: userInfo.bio, notifID: userInfo.notifID, dpUID: nil, image: image, actionBtnTitle: "Edit Profile")
            DispatchQueue.main.async {
                self.tableView.reloadData()
            }
        }
        else{
            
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
        button.setImage(UIImage.init(systemName: "chevron.up"), for: .normal)
        let configuration = UIImage.SymbolConfiguration.init(pointSize: 17, weight: UIImage.SymbolWeight.black, scale: UIImage.SymbolScale.large)
        button.setPreferredSymbolConfiguration(configuration, forImageIn: .normal)
        
        return UIBarButtonItem(customView: view)
        
    }()
    
    @objc func backToFeed(_ sender: UIButton){
        cache.clearMemory()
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
        guard let searchDate = currentDate(asString: true, dateToUse: Date(), toFirestoreFormat: true).0 else{
            
            return}
        var query: Query! = nil
        //REMOVE LATER
        //
        if fromInterval == ""{
            query = Firestore.firestore().collection("Users").document(userInfo.uid).collection("Chats").whereField("Timestamp", isLessThanOrEqualTo: searchDate).limit(to: 8).order(by: "Timestamp", descending: true)
        }
        else{
            query = Firestore.firestore().collection("Users").document(userInfo.uid).collection("Chats").whereField("Timestamp", isLessThan: fromInterval).limit(to: 8).order(by: "Timestamp", descending: true)
        }
        query.getDocuments(completion: {[weak self] (snapDocuments, err) in
            if let err = err {
                print("Error getting documents: \(err)")
                
                completed(false, nil)
                return
            }
            else{
                if snapDocuments?.isEmpty ?? true{
                    
                    completed(false, nil)
                }
                else{
                    guard let snaps = snapDocuments?.documents else {
                        
                        return}
                    if snapDocuments?.metadata.isFromCache ?? false{
                        
                        completed(false, snaps)
                    }
                    else{
                        switch fromInterval{
                        case "":
                            let isSame = snaps.compactMap({$0.documentID}) == self?.loadedchats.compactMap({$0.chatID})

                            self?.removeOldFeedPosts(snaps: snaps) {
                                if isSame{
                                    
                                    completed(false, snaps)
                                }
                                else{
                                    
                                    completed(true, snaps)
                                    self?.sortDownloadedChats(snaps: snaps)
                                }
                            }
                        default:
                            
                            completed(true, snaps)
                            self?.sortDownloadedChats(snaps: snaps)
                        }
                    }
                }
            }
        })
    }
    
    func removeOldFeedPosts(snaps: [QueryDocumentSnapshot], completed: @escaping () -> ()){
        let isSame = snaps.compactMap({$0.documentID}) == self.loadedchats.compactMap({$0.chatID})

        let filtered = loadedchats.removeDuplicates()
        if filtered.count == 0{
            completed()
            return
        }
        else{
            
            for (index, chat) in filtered.enumerated(){
                switch SDImageCache.shared.diskImageDataExists(withKey: chat.userImageID){
                    
                case true:
                    
                    SDImageCache.shared.removeImage(forKey: chat.userImageID, withCompletion: {
                        switch chat.isPic{
                        case true:
                            if !isSame{
                                if SDImageCache.shared.diskImageDataExists(withKey: chat.chatID){
                                    SDImageCache.shared.removeImage(forKey: chat.chatID, withCompletion: {
                                        if index == filtered.count - 1{
                                            completed()
                                        }
                                    })
                                }
                                else{
                                    fallthrough
                                }
                            }
                            else{
                                fallthrough
                            }
                        default:
                            if index == filtered.count - 1{
                                completed()
                            }
                        }
                    })
                default:
                    if index == filtered.count - 1{
                        completed()
                    }
                }
            }
        }
    }
    
    
    
    func sortDownloadedChats(snaps: [QueryDocumentSnapshot]){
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
                        self.loadedchats.append(GroupChat(uid: uid, isPic: false, picID: nil, chatCaption: caption, fullName: nil, username: nil, chatID: snap.documentID, userImageID: nil, timestamp: timestamp, isActive: false, index: index, activeTime: activeTime, activeTimeDiff: nil, timestampDiff: nil, fromCache: false, imageHeight: nil, isPortrait: nil))
                    }
                    else{
                       fallthrough
                    }
                case .none:
                    self.loadedchats.append(GroupChat(uid: uid, isPic: true, picID: snap.documentID, chatCaption: caption, fullName: nil, username: nil, chatID: snap.documentID, userImageID: nil, timestamp: timestamp, isActive: false, index: index, activeTime: activeTime, activeTimeDiff: nil,  timestampDiff: nil, fromCache: false, imageHeight: localImageHeight, isPortrait: imageWidth?.isLess(than: imageHeight ?? 0)))
                }
                self.tableView.performBatchUpdates({
                    self.tableView.insertRows(at: [IndexPath(row: self.loadedchats.count - 1, section: 0)], with: .none)
                }, completion: { finished in
                    if finished{
                        if snap == snaps.last{
                            self.loadedchats.saveAllObjects(type: "Chats", name: "Chats")
                        }
                    }
                })
            }
        }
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
    
    override func didReceiveMemoryWarning() {
        
        DispatchQueue.global(qos: .background).sync {
            SDImageCache.shared.clearMemory()
        }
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
    
    func setUserInfo(username: String?, fullname: String?, image: UIImage?, bio: String?, notifID: String?, dpUID: String?){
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
        if let notifIDToSet = notifID{
            UserDefaults.standard.set(notifIDToSet, forKey: "NOTIF_ID")
            userInfo.notifID = notifIDToSet
        }
        if let dpIDToSet = dpUID{
            UserDefaults.standard.set(dpIDToSet, forKey: "DP_ID")
            userInfo.dpID = dpIDToSet
            guard let img = image else{return}
            userInfo.dp = img
            SDImageCache.shared.storeImageData(toDisk: img.jpegData(compressionQuality: 1.0), forKey: dpIDToSet)
        }
    }
}



