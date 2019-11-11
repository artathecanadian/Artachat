//
//  FeedVC.swift
//  Artachat
//
//  Created by Artak on 2019-10-23.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import UIKit
import FirebaseFirestore
import FirebaseStorage
import SwiftKeychainWrapper
import FirebaseUI
import AudioToolbox
import AVFoundation



typealias DownloadComplete = () -> ()
public let dateUnits = ["year", "month", "week", "day", "hour", "minute", "second"]
public let userCalendar = Calendar.current


class GroupChat: Codable, Equatable{
    
    static func == (lhs: GroupChat, rhs: GroupChat) -> Bool {
        return true
    }
    
    
    
    var uid = String()
    var isPic = Bool()
    var picID: String? = nil
    var chatCaption: String? = nil
    var username: String? = nil
    var fullName: String? = nil
    var imageData: Data? = nil
    var userImage: Data? = nil
    var chatID = String()
    var userImageID: String? = nil
    var timestamp: String! = nil
    var isActive: Bool! = nil
    var index: Int! = nil
    var activeTime: String! = nil
    var activeTimeDiff: String! = nil
    var timestampDiff: String! = nil
    var fromCache = Bool()
    
    init(uid: String, isPic: Bool, picID: String?, chatCaption: String?, fullName: String?, username: String?, imageData: Data?, userImage: Data?, chatID: String, userImageID: String?, timestamp: String!, isActive: Bool!, index: Int!, activeTime: String!, activeTimeDiff: String!, timestampDiff: String!, fromCache: Bool) {
        
        self.uid = uid
        self.isPic = isPic
        self.picID = picID
        self.chatCaption = chatCaption
        self.username = username
        self.fullName = fullName
        self.userImage = userImage
        self.chatID = chatID
        self.userImageID = userImageID
        self.timestamp = timestamp
        self.isActive = isActive
        self.index = index
        self.activeTime = activeTime
        self.activeTimeDiff = activeTimeDiff
        self.timestampDiff = timestampDiff
        self.fromCache = fromCache
    }
    
    convenience init() {
        self.init(uid: "", isPic: false, picID: nil, chatCaption: nil, fullName: nil, username: "", imageData: defaultDP!.jpegData(compressionQuality: 0.5)!, userImage: nil, chatID: "", userImageID: nil, timestamp: nil, isActive: nil, index: nil, activeTime: nil, activeTimeDiff: nil, timestampDiff: nil, fromCache: false)
    }
    
}

class FeedVC: UITableViewController, UISearchBarDelegate {
    
    var loadedchats = [GroupChat]()
    var isLoading = Bool()
    let uid = KeychainWrapper.standard.string(forKey: "USER")
    var downloader = SDWebImageDownloader.init(config: SDWebImageDownloaderConfig.default)

    var tokens = [String]()
    
    var chatClass: GroupChat! = nil
          
    var downloadCount = 0
    
    struct TimeUnits{
        
        let stringUnits: [String] = []
        let cmpntUnits: [DateComponents] = []
        
    }
    
    private struct Const {
        /// Image height/width for Large NavBar state
        static let ImageSizeForLargeState: CGFloat = 60
        /// Margin from right anchor of safe area to right anchor of Image
        static let ImageRightMargin: CGFloat = 20 //
        /// Margin from bottom anchor of NavBar to bottom anchor of Image for Large NavBar state
        static let ImageBottomMarginForLargeState: CGFloat = 15 //
        /// Margin from bottom anchor of NavBar to bottom anchor of Image for Small NavBar state
        static let ImageBottomMarginForSmallState: CGFloat = 15
        /// Image height/width for Small NavBar state
        static let ImageSizeForSmallState: CGFloat = 60
        /// Height of NavBar for Small state. Usually it's just 44
        static let NavBarHeightSmallState: CGFloat = 44
        /// Height of NavBar for Large state. Usually it's just 96.5 but if you have a custom font for the title, please make sure to edit this value since it changes the height for Large state of NavBar
        static let NavBarHeightLargeState: CGFloat = 96.5
    }
    
    
    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        
        if tableView == self.tableView{
            return loadedchats.count
        }
        else{
            return loadedUsers.count
        }
    }
    
    override func awakeFromNib() {
        self.loadUserInfo()
    }
    
    lazy var profileBtn: UIBarButtonItem? = {
     

        guard let navigationBar = self.navigationController?.navigationBar else { return nil }

        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        
        let heightToSet = navigationBar.frame.height - 10
        
        NSLayoutConstraint.activate([
            view.heightAnchor.constraint(equalToConstant: heightToSet),
            view.widthAnchor.constraint(equalTo: view.heightAnchor)
        ])
   
        let button = UIButton(frame: CGRect(x: 0, y: 0, width: heightToSet, height: heightToSet))
        button.addTarget(self, action: #selector(segueToProfile(_:)), for: .touchUpInside)
             
        button.setImage(userInfo.dp, for: .normal)
             
        button.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(button)
        
        NSLayoutConstraint.activate([
            button.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 0),
            button.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: 0),
            button.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: 0),
            button.topAnchor.constraint(equalTo: view.topAnchor, constant: 0)
        ])
        
        button.layer.cornerRadius = button.frame.height / 2
        button.clipsToBounds = true
        button.layer.borderWidth = 2
   
        return UIBarButtonItem(customView: view)
    }()
    
    lazy var searchBar: UISearchBar = {
        
        let search = UISearchBar()
        search.delegate = self
        search.autocapitalizationType = .none
        search.returnKeyType = .search
        search.searchBarStyle = .default
        search.keyboardType = .alphabet
        search.tintColor = UIColor(named: "LoadingColor")
        search.placeholder = "Search People"
        search.searchTextField.font = UIFont(name: "ArialRoundedMTBold", size: 18)
        search.searchTextField.adjustsFontSizeToFitWidth = true
        search.isTranslucent = false
        search.searchTextField.minimumFontSize = 15
        let attributes:[NSAttributedString.Key:Any] = [
            NSAttributedString.Key.foregroundColor : UIColor.label,
            NSAttributedString.Key.backgroundColor : UIColor.clear,
            NSAttributedString.Key.font : UIFont(name: "ArialRoundedMTBold", size: 18)!
        ]
        
        UITextField.appearance(whenContainedInInstancesOf: [UISearchBar.self]).backgroundColor = UIColor(named: "ProfileMask")
        
        UIBarButtonItem.appearance(whenContainedInInstancesOf: [UISearchBar.self]).setTitleTextAttributes(attributes, for: .normal)
        
        
        return search
    }()
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        if let view = profileBtn?.customView{
            if let button = view.subviews.first as? UIButton{
                button.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
            }
        }
    }
    
    private func setupUI(image: UIImage) {

        
        if let view = profileBtn?.customView{
            if let button = view.subviews.first as? UIButton{
                button.setImage(image, for: .normal)
                button.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
                   
            }
        }
        
        navigationItem.setRightBarButton(profileBtn, animated: false)
        //button.layer.cornerRadius = Const.ImageSizeForLargeState / 2

        //button.clipsToBounds = true
        
    }
    
    lazy var searchTable: UITableView = {
         
            
         let load = UITableView.init(frame: CGRect(x: 0, y: 0, width: self.tableView.frame.width, height: self.tableView.frame.height))
        load.separatorStyle = .none
        let safe = self.view.safeAreaLayoutGuide
        load.translatesAutoresizingMaskIntoConstraints = false
         
        self.view.addSubview(load)
        self.view.bringSubviewToFront(load)
         
        load.leadingAnchor.constraint(equalTo: safe.leadingAnchor).isActive = true
         load.trailingAnchor.constraint(equalTo: safe.trailingAnchor).isActive = true
         load.topAnchor.constraint(equalTo: safe.topAnchor).isActive = true
         load.bottomAnchor.constraint(equalTo: safe.bottomAnchor).isActive = true
         
        load.backgroundColor = UIColor.systemBackground.withAlphaComponent(0.85)
        load.isHidden = true
         
         return load
     }()
    
    
    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        self.navigationItem.rightBarButtonItem?.customView?.isHidden = true
        print(searchTable.frame)
        searchTable.isHidden = false
        self.tableView.isScrollEnabled = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.01){
            searchBar.setShowsCancelButton(true, animated: true)
        }

        UIView.animate(withDuration: 0.2, animations: {
            self.searchTable.alpha = 1.0
        }, completion: {(finished : Bool) in })
    }
    
    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        
        searchBar.resignFirstResponder()
        self.loadedUsers.removeAll()
        searchTable.reloadData()
        searchBar.text?.removeAll()
        UIView.animate(withDuration: 0.2, animations: {
            
            self.searchTable.alpha = 0.0
        }, completion: {(finished : Bool) in
            self.searchTable.isHidden = true
            self.tableView.isScrollEnabled = true
        })
        
        self.navigationItem.rightBarButtonItem?.customView?.isHidden = false

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.01){
            searchBar.setShowsCancelButton(false, animated: true)
        }
        
    }
    
    
    var loadedUsers = [UserInfo]()
    var selectedUser: UserInfo? = UserInfo()
    
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        
        
        
        if searchText == ""{
            self.loadedUsers.removeAll()
            self.searchTable.reloadData()
            //self.getFollowers()
            
        }
        else{
            //searchBar.isLoading = true
            let lowerCaseSearchText = searchText.lowercased()
            Firestore.firestore().collection("Users").whereField("Username", isGreaterThanOrEqualTo: lowerCaseSearchText).whereField("Username", isLessThanOrEqualTo: lowerCaseSearchText + "\u{f8ff}").limit(to: 8).getDocuments(completion: { query, error in
                
                //searchBar.isLoading = false
                if error != nil{
                    print(error?.localizedDescription ?? "null")
                }
                else{
                    self.loadedUsers.removeAll()
                    if let documents = query?.documents{
                        if documents.count != 0{
                            print(documents)
                            for document in documents{
                                let uid = document.documentID
                                let username = document["Username"] as? String
                                let fullname = document["Full Name"] as? String
                                let bio = document["Bio"] as? String
                                let dpLink = document["ProfilePicID"] as? String
                                let notifID = document["Notification ID"] as? String
                                let user = UserInfo(uid: uid, dp: nil, dpID: dpLink ?? "nil", username: username ?? "null", fullName: fullname ?? "null", bio: bio ?? "", notifID: notifID ?? "", userFollowing: nil)
                                self.loadedUsers.append(user)
                                self.searchTable.reloadData()
                                let ref = Storage.storage().reference()
                                ref.child(uid + "/" + "profile_pic-" + (dpLink ?? "null") +
                                    ".png").downloadURL(completion: { url, error in
                                    if error != nil{
                                        print(error?.localizedDescription ?? "")
                                    }
                                    else{
                                        
                                        self.downloader.requestImage(with: url, options: .scaleDownLargeImages, context: nil, progress: nil, completed: { (image, data, error, finished) in
                                            if error != nil{
                                                print(error?.localizedDescription ?? "")
                                                return
                                            }
                                            else{
                                                
                                                user.dp = UIImage(data: data!)
                                                if let index = self.loadedUsers.firstIndex(where: {$0.uid == uid}){
                                                    self.searchTable.performBatchUpdates({
                                                        self.searchTable.reloadRows(at: [IndexPath(row: index, section: 0)], with: .automatic)
                                                    }, completion: nil)
                                                }
                                            }
                                        })
                                    }
                                })
                            }
                        }
                        else{
                            self.searchTable.reloadData() //No Results
                        }
                    }
                }
            })
        }
    }
    
    
    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
    }
    
    
    
    
    @objc func segueToProfile(_ sender: UIButton){
        
        self.performSegue(withIdentifier: "ToProfile", sender: nil)
    }
        
    
    var downloadingProfiles = [String]()

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        
        if tableView == self.tableView{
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
        else{
            let cell = tableView.dequeueReusableCell(withIdentifier: "search", for: indexPath) as? SearchUserTableViewCell
            let user = self.loadedUsers[indexPath.row]
            if let dp = user.dp{
                cell?.spinner.removeFromSuperview()
                cell?.userImageView.image = dp
            }
            else{
                //cell?.spinner.animate()
            }
            cell?.usernameLbl.text = "@" + user.username
            cell?.fullnameLbl.text = user.fullName
            return cell!
        }
    }
    
    
    @objc func newchat(_ sender: UIBarButtonItem){
        self.performSegue(withIdentifier: "newchat", sender: nil)
    }
    
    
    
    @objc func refresh(_ sender: BouncingTitleRefreshControl){
                
        if !isLoading{
            isLoading = true
            sender.animateRefresh()
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.downloadChats(){
                    self.isLoading = false
                    if sender.isRefreshing{
                        sender.endRefreshing()
                    }
                }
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
                        self.tableView.reloadRows(at: [IndexPath(row: i, section: 0)], with: .none)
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

        tableView.register(UINib(nibName: "ChatWithPictureCell", bundle: nil), forCellReuseIdentifier: "PictureGroupChat")
        tableView.register(UINib(nibName: "ChatWithTextCell", bundle: nil), forCellReuseIdentifier: "TextGroupChat")
        searchTable.delegate = self
        searchTable.dataSource = self
        searchTable.register(UINib(nibName: "SearchUserTableViewCell", bundle: nil), forCellReuseIdentifier: "search")
        //searchTable.register(EmptySearchTableViewCell.self, forCellReuseIdentifier: "emptySearch")
        self.navigationController?.navigationBar.layer.shadowColor = nil
        
        let refresher = BouncingTitleRefreshControl(title: "artachat")
        refresher.addTarget(self, action: #selector(self.refresh(_:)), for: UIControl.Event.valueChanged)
        
        //userInfo.dp = userInfo.defaultDP
        //userInfo.username = "artathecanadiann"
        //userInfo.fullName = "arta"
        
        //let l = customView.constraints.first(where: {$0.})
              
              //refresher.attributedTitle = NSAttributedString(string: "Pull to Refresh 👽")
              
        //self.tableView.refreshControl = refresher
        self.tableView.addSubview(refresher)

        //backgroundView.addSubview(spinner)
        //spinner.animate()
        
        let image = userInfo.dp
        
        self.setupUI(image: image!)
        self.navigationItem.titleView = searchBar

        
        
        
        //contentInset.left = 0
        //self.tableView.contentInset.right = 0

        //backgroundView.startAnimating()
        

        self.navigationController?.navigationBar.setBackgroundImage(UIImage(), for: UIBarMetrics.default)
        self.navigationController?.navigationBar.shadowImage = UIImage()
        //
        //userInfo.dp = UIImage(named: "night")
        
        
        //^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        tableView.setContentOffset(CGPoint(x: 0, y: tableView.contentOffset.y - (refresher.frame.size.height)), animated: true)
        
        refresher.beginRefreshing()
        
        loadedchats.checkAndLoadChats(vc: self, type: "FeedChats") { count in
            //print(self.loadedchats[self.loadedchats.count - 1].username)

            DispatchQueue.main.async{
                //print(loaded[loaded.count - 1].username)
                switch count{
                case .some:
                    if count == self.loadedchats.count{
                        fallthrough
                    }
                case .none:
                    self.refresh(refresher)
                }
            }
        }
        
        // Do any additional setup after loading the view.
    }
    
    override func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        
        if tableView.contentOffset.y >= (tableView.contentSize.height - tableView.frame.size.height){
            print("fromScroll")
            if let last = self.loadedchats.last{
                if let interval = last.timestamp{
                    if self.isLoading{
                        self.isLoading = true
                        self.getChats(fromInterval: interval){_,_ in
                             self.isLoading = false
                        }
                    }
                }
            }
        }
    }
    
    override func scrollViewDidScroll(_ scrollView: UIScrollView) {
    }
    
    var currentchatsJSON: [DocumentSnapshot]!

    
    func getChats(fromInterval: String, completed: @escaping (Bool?, [DocumentSnapshot]?) -> ()){
        
        
        if !Reachability.isConnectedToNetwork(){
            completed(false, nil)
        }
        else{
            
        }
        
        
        /*
         QUERY COMMENTS:
         - ORDERING THE "Timestamp" VALUE BY THE EARLIEST TIME
         - STARTING FROM THE LOCAL \(fromInterval) VAR
         - RETRIEVING DOCUMENT SNAPSHOTS IN THE \(snapDocuments) VAR
         - IF THERE IS AN ERROR, IT WILL BE IN THE \(err) VAR
         - A COMMENT WILL EITHER BE A PICTURE OR TEXT, NOT BOTH
         */
        guard let searchDate = currentDate(asString: true, dateToUse: Date(), toFirestoreFormat: true).0 else{return}
        var myFollowing = userInfo.userFollowing
        var query: Query! = nil
        //REMOVE LATER
        
        if myFollowing == nil{
            myFollowing = [String]()
           
        }
        myFollowing?.append("tl1oOs1NXdeHsium7ZygweBc7YO2")
        //
        for followingUID in myFollowing ?? []{
            
            print(followingUID)
            if fromInterval == ""{
                query = Firestore.firestore().collection("Users").document(followingUID).collection("Chats").whereField("Timestamp", isLessThanOrEqualTo: searchDate).limit(to: 8).order(by: "Timestamp", descending: true)
            }
            else{
                query = Firestore.firestore().collection("Users").document(followingUID).collection("Chats").whereField("Timestamp", isLessThan: fromInterval).limit(to: 8).order(by: "Timestamp", descending: true)
            }
            
            query.getDocuments(completion: { (snapDocuments, err) in
                
                if err != nil {
                    print("Error getting documents: \(err!)")
                    completed(false, nil)
                    return
                }
                else if snapDocuments?.isEmpty ?? true{
                    if fromInterval == ""{
                        completed(false, nil)
                    }
                    
                }
                else {
                    
                    switch fromInterval{
                    case "":
                        
                        if self.currentchatsJSON == snapDocuments?.documents{
                            completed(false, nil)
                            return
                        }
                        else{
                            self.downloader.cancelAllDownloads()
                            completed(true, snapDocuments?.documents)
                            fallthrough
                        }
                    default:
                        guard let snaps = snapDocuments?.documents else {return}
                        for (index, snap) in snaps.enumerated(){ // LOADED DOCUMENTS FROM \(snapDocuments)
                            if !self.loadedchats.contains(where: {$0.chatID == snap.documentID}){
                                let timestamp = snap["Timestamp"] as? String
                                let isPic = snap["Picture"] as? Bool
                                let activeTime = snap["Active"] as? String
                                let uid = snap["UID"] as! String
                                let caption = snap["Caption"] as? String
                                
                                switch caption{
                                    
                                case .some:
                                    if isPic == false{
                                        self.loadedchats.append(GroupChat(uid: uid, isPic: false, picID: nil, chatCaption: caption, fullName: nil, username: nil, imageData: nil, userImage: nil, chatID: snap.documentID, userImageID: nil, timestamp: timestamp, isActive: false, index: index, activeTime: activeTime, activeTimeDiff: nil, timestampDiff: nil, fromCache: false))
                                    }
                                    else{
                                       fallthrough
                                    }
                                case .none:
                                    self.loadedchats.append(GroupChat(uid: followingUID, isPic: true, picID: snap.documentID, chatCaption: caption, fullName: nil, username: nil, imageData: nil, userImage: nil, chatID: snap.documentID, userImageID: nil, timestamp: timestamp, isActive: false, index: index, activeTime: activeTime, activeTimeDiff: nil,  timestampDiff: nil, fromCache: false))
                                }

                                    
                                
                                self.tableView.performBatchUpdates({
                                    self.tableView.insertRows(at: [IndexPath(row: self.loadedchats.count - 1, section: 0)], with: .fade)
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
    }
   
    
    var cellHeights: [IndexPath: CGFloat] = [:]
    
    ///* Dynamic Cell Sizing *///
    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        ///For every cell, retrieve the height value and store it in the dictionary
        if tableView == self.tableView{
            cellHeights[indexPath] = cell.frame.size.height
        }
    }
    
    override func tableView(_ tableView: UITableView, estimatedHeightForRowAt indexPath: IndexPath) -> CGFloat {
        
        if tableView == self.tableView{
            return cellHeights[indexPath] ?? 70.0
        }
        else{
            return 70
        }
    }
    
    //LOAD COMMENTER'S PROFILE PICTURE INTO THE COMMENT CELL
    
    var chatToOpen = GroupChat()

    
    override func viewWillDisappear(_ animated: Bool) {
        
    }
    
    
    override func viewWillAppear(_ animated: Bool) {
        
        self.selectedUser = nil

        if let indexPath = self.searchTable.indexPathForSelectedRow{
            self.searchTable.deselectRow(at: indexPath, animated: true)
        }
        if self.loadedUsers.contains(where: {$0.username.isEmpty || $0.fullName.isEmpty || $0.dp == nil}){
            self.loadedUsers.removeAll()
            self.searchBar.text?.removeAll()
            DispatchQueue.main.async {
                self.searchTable.reloadData()
            }
        }
    }
   
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
        if tableView == self.tableView{
            chatToOpen = self.loadedchats[indexPath.row]
            self.performSegue(withIdentifier: "ToChat", sender: nil)
        }
        else if tableView == searchTable{
            self.selectedUser = self.loadedUsers[indexPath.row]
            self.performSegue(withIdentifier: "ToFriend", sender: nil)
        }
    }
    
    // MARK: - Navigation
    
    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        
        if let nav = segue.destination as? UINavigationController{
            
            if let user = nav.viewControllers.first as? UserVC{
                
            }
        }
        else if let friend = segue.destination as? FriendVC{
            friend.friendInfo = selectedUser!
        }
        /*
        if let full = segue.destination as? FullchatViewController{
            full.chat = chatClass
            chatClass = nil
            full.fromProfile = false
            full.hidesBottomBarWhenPushed = true
        }
 */
    }
    
    deinit {
        downloader.invalidateSessionAndCancel(true)
    }
    
}


extension UITableView{
    
    func loadUserHeaderFromNib(){
        self.tableHeaderView = UINib(
            nibName: "ProfileHeaderView",
            bundle: nil
        ).instantiate(withOwner: nil, options: nil)[0] as? UIView
    }
}

extension UIViewController{
    
    func loadUserInfo(){
        //KeychainWrapper.standard.set("vK39Da3RIGVGsgBgpdkj0CWdtdW2", forKey: "UID")
        let uid = KeychainWrapper.standard.string(forKey: "UID")!
        userInfo.uid = uid

        let username = KeychainWrapper.standard.string(forKey: "USERNAME") ?? "null"
        userInfo.username = username
        let fullname = KeychainWrapper.standard.string(forKey: "FULLNAME") ?? "null"
        userInfo.fullName = fullname

        let profilePic = self.loadImage(withName: "PROFILE_PICTURE", type: "UserDP") ?? defaultDP!
        userInfo.dp = profilePic
        
        if let bio = KeychainWrapper.standard.string(forKey: "BIO"){
            userInfo.bio = bio
        }
        if let dpID = KeychainWrapper.standard.string(forKey: "DP_ID"){
            userInfo.dpID = dpID
        }
        if let notifID = KeychainWrapper.standard.string(forKey: "NOTIF_ID"){
            userInfo.notifID = notifID
        }
    }
}
