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
    var imageHeight: CGFloat?
    var isPortrait: Bool?

    
    init(uid: String, isPic: Bool, picID: String?, chatCaption: String?, fullName: String?, username: String?, imageData: Data?, userImage: Data?, chatID: String, userImageID: String?, timestamp: String!, isActive: Bool!, index: Int!, activeTime: String!, activeTimeDiff: String!, timestampDiff: String!, fromCache: Bool, imageHeight: CGFloat?, isPortrait: Bool?) {
        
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
        self.imageHeight = imageHeight
        self.isPortrait = isPortrait
    }
    
    convenience init() {
        self.init(uid: "", isPic: false, picID: nil, chatCaption: nil, fullName: nil, username: "", imageData: defaultDP!.jpegData(compressionQuality: 0.5)!, userImage: nil, chatID: "", userImageID: nil, timestamp: nil, isActive: nil, index: nil, activeTime: nil, activeTimeDiff: nil, timestampDiff: nil, fromCache: false, imageHeight: nil, isPortrait: nil)
    }
    
}

class FeedVC: UITableViewController, UISearchBarDelegate {
    
    var loadedchats = [GroupChat]()
    var isLoading = Bool()
    let uid = UserDefaults.standard.string(forKey: "USER")
    var downloader = SDWebImageDownloader.init(config: SDWebImageDownloaderConfig.default)

    var tokens = [String]()
    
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
    
    lazy var rightNavItems: UIBarButtonItem? = {
     

        guard let navigationBar = self.navigationController?.navigationBar else { return nil }

        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        
        let heightToSet = navigationBar.frame.height - 10
        
        NSLayoutConstraint.activate([
            view.heightAnchor.constraint(equalToConstant: heightToSet),
        ])
        
        let stack = UIStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .horizontal
        stack.spacing = 0
        stack.alignment = .fill
        stack.distribution = .fillEqually
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 0),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: 0),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: 0),
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 0)
        ])
        
        let button = UIButton(frame: CGRect(x: 0, y: 0, width: heightToSet, height: heightToSet))
        button.accessibilityIdentifier = "ProfileBtn"
        button.layer.cornerRadius = button.frame.height / 2
        button.clipsToBounds = true
        button.layer.borderWidth = 2
        button.addTarget(self, action: #selector(segueToProfile(_:)), for: .touchUpInside)
        button.setImage(userInfo.dp, for: .normal)
        button.imageView?.contentMode = .scaleAspectFill
        button.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            button.heightAnchor.constraint(equalToConstant: heightToSet),
            button.widthAnchor.constraint(equalTo: button.heightAnchor)
        ])
        
        let cancelBtn = UIButton()
        cancelBtn.accessibilityIdentifier = "CancelBtn"
        cancelBtn.setTitle("Cancel", for: .normal)
        cancelBtn.setTitleColor(.label, for: .normal)
        cancelBtn.addTarget(self, action: #selector(cancelSearch), for: .touchUpInside)
        cancelBtn.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            cancelBtn.heightAnchor.constraint(equalToConstant: heightToSet),
            cancelBtn.widthAnchor.constraint(greaterThanOrEqualTo: cancelBtn.heightAnchor)
        ])

        stack.addArrangedSubview(button)
        stack.addArrangedSubview(cancelBtn)
        cancelBtn.isHidden = true
        
        return UIBarButtonItem(customView: view)
    }()
    
    
    
    override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
        if let button = self.getProfileBtn(){
            button.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
        }
    }
    
    func getProfileBtn() -> UIButton?{
        guard let view = rightNavItems?.customView
            else{return nil}
        guard let stack = view.subviews.first as? UIStackView
            else{return nil}
        guard let button = stack.arrangedSubviews.first(where: {$0.accessibilityIdentifier == "ProfileBtn"}) as? UIButton
            else{return nil}
        return button
    }
    
    private func setupUI(image: UIImage) {

        if let button = self.getProfileBtn(){
            button.setImage(image, for: .normal)
            button.layer.borderColor = UIColor(named: "ProfileMask")?.cgColor
        }
        
        navigationItem.setRightBarButton(rightNavItems, animated: false)

    }
    
    
    func showCancelBtn(){
        guard let buttons = (self.rightNavItems?.customView?.subviews.first as? UIStackView)?.arrangedSubviews as? [UIButton] else{
            return}
        
        let profileBtn = buttons.first(where: {$0.accessibilityIdentifier == "ProfileBtn"})
        let cancelBtn = buttons.first(where: {$0.accessibilityIdentifier == "CancelBtn"})

        profileBtn?.isHidden = true
        
        cancelBtn?.alpha = 0.0
        UIView.animate(withDuration: 0.1, animations: {
            cancelBtn?.isHidden = false
            cancelBtn?.alpha = 1.0
            self.navigationController?.navigationBar.setNeedsLayout()
            self.navigationController?.navigationBar.layoutIfNeeded()
        })
    }
    
    func hideCancelBtn(){
        guard let buttons = (self.rightNavItems?.customView?.subviews.first as? UIStackView)?.arrangedSubviews as? [UIButton] else{
            return}
        
        let profileBtn = buttons.first(where: {$0.accessibilityIdentifier == "ProfileBtn"})
        let cancelBtn = buttons.first(where: {$0.accessibilityIdentifier == "CancelBtn"})

        cancelBtn?.isHidden = true
        profileBtn?.alpha = 0.0
        UIView.animate(withDuration: 0.1, animations: {
            profileBtn?.isHidden = false
            profileBtn?.alpha = 1.0
            self.navigationController?.navigationBar.setNeedsLayout()
            self.navigationController?.navigationBar.layoutIfNeeded()
        })
    }

    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        FeedVC.searchTable.isHidden = false
        self.tableView.isScrollEnabled = false
        self.showCancelBtn()
        UIView.animate(withDuration: 0.1, animations: {
            FeedVC.searchTable.alpha = 1.0
        }, completion: {(finished : Bool) in })
    }
    
    @objc func cancelSearch(){
        FeedVC.searchBar.resignFirstResponder()
        self.loadedUsers.removeAll()
        FeedVC.searchTable.reloadData()
        FeedVC.searchBar.text?.removeAll()
        UIView.animate(withDuration: 0.1, animations: {
            
            FeedVC.searchTable.alpha = 0.0
        }, completion: {(finished : Bool) in
            FeedVC.searchTable.isHidden = true
            self.tableView.isScrollEnabled = true
        })
        self.hideCancelBtn()
    }
    
    
    
    var loadedUsers = [UserInfo]()
    var selectedUser: UserInfo? = UserInfo()
    
    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        
        
        
        if searchText == ""{
            self.loadedUsers.removeAll()
            FeedVC.searchTable.reloadData()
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

                                if uid == userInfo.uid{
                                    user.dp = userInfo.dp
                                    user.dpID = userInfo.dpID
                                    self.loadedUsers.append(user)
                                    FeedVC.searchTable.reloadData()
                                    continue
                                }
                                
                                self.loadedUsers.append(user)
                                FeedVC.searchTable.reloadData()
                                let ref = Storage.storage().reference()
                                ref.child(uid + "/" + "profile_pic-" + (dpLink ?? "null") +
                                    ".png").downloadURL(completion: { url, error in
                                    if error != nil{
                                        print(error?.localizedDescription ?? "")
                                    }
                                    else{
                                        
                                        self.downloader.requestImage(with: url, options: [.scaleDownLargeImages, .refreshCached], context: nil, progress: nil, completed: { (image, data, error, finished) in
                                            if error != nil{
                                                print(error?.localizedDescription ?? "")
                                                return
                                            }
                                            else{
                                                
                                                user.dp = UIImage(data: data!)
                                                if let index = self.loadedUsers.firstIndex(where: {$0.uid == uid}){
                                                    FeedVC.searchTable.performBatchUpdates({
                                                        FeedVC.searchTable.reloadRows(at: [IndexPath(row: index, section: 0)], with: .none)
                                                    }, completion: nil)
                                                }
                                            }
                                        })
                                    }
                                })
                            }
                        }
                        else{
                            FeedVC.searchTable.reloadData() //No Results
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
            cell?.userImageView.image = nil

            if let dp = user.dp{
                cell?.spinner.isHidden = true
                cell?.userImageView.image = dp
            }
            else{
                cell?.spinner.isHidden = false
                cell?.spinner.animate()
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
            if sender.isRefreshing{
                sender.animateRefresh()
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                self.downloadChats(){
                    self.isLoading = false
                    sender.endRefreshing()
                }
            }
        }
        else{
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
        if let button = self.getProfileBtn(){
            button.setImage(userInfo.dp, for: .normal)
        }
    }
    
    override func viewDidLayoutSubviews() {
    }
    
    
    
    
    var myFollowing = userInfo.userFollowing ?? []

 
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        //tableView.allowsSelection = false

        tableView.register(UINib(nibName: "ChatWithPictureCell", bundle: nil), forCellReuseIdentifier: "PictureGroupChat")
        tableView.register(UINib(nibName: "ChatWithTextCell", bundle: nil), forCellReuseIdentifier: "TextGroupChat")
        FeedVC.searchTable.delegate = self
        FeedVC.searchTable.dataSource = self
        self.setSearchTableConstraints()
        FeedVC.searchBar.delegate = self
        FeedVC.searchTable.register(UINib(nibName: "SearchUserTableViewCell", bundle: nil), forCellReuseIdentifier: "search")
        //FeedVC.searchTable.register(EmptyFeedVC.searchTableViewCell.self, forCellReuseIdentifier: "emptySearch")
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

        let image = userInfo.dp
        
        self.setupUI(image: image!)
        self.navigationItem.titleView = FeedVC.searchBar
        
        
        //UserDefaults.standard.set("vK39Da3RIGVGsgBgpdkj0CWdtdW2", forKey: "UID") //Arta
        //UserDefaults.standard.set("tl1oOs1NXdeHsium7ZygweBc7YO2", forKey: "UID") //Arvin
        //UserDefaults.standard.set("te7lsnwiPUMyj85O4Q5Tkvuu3VH3", forKey: "UID") //Dad
        
        if userInfo.uid == "vK39Da3RIGVGsgBgpdkj0CWdtdW2"{
            myFollowing.append("tl1oOs1NXdeHsium7ZygweBc7YO2") //Arta
            myFollowing.append("te7lsnwiPUMyj85O4Q5Tkvuu3VH3")
        }
        else if userInfo.uid == "tl1oOs1NXdeHsium7ZygweBc7YO2"{ //Arvin
            myFollowing.append("vK39Da3RIGVGsgBgpdkj0CWdtdW2")
            myFollowing.append("te7lsnwiPUMyj85O4Q5Tkvuu3VH3")
        }
        else if userInfo.uid == "te7lsnwiPUMyj85O4Q5Tkvuu3VH3"{ //Dad
            myFollowing.append("vK39Da3RIGVGsgBgpdkj0CWdtdW2")
            myFollowing.append("tl1oOs1NXdeHsium7ZygweBc7YO2")
        }
        
        
        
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
    
    override func scrollViewDidScroll(_ scrollView: UIScrollView) {
    }
    
    var currentchatsJSON: [DocumentSnapshot]!

    
    func getChats(fromInterval: String, completed: @escaping (Bool?, [DocumentSnapshot]?) -> ()){
        
        
        if !Reachability.isConnectedToNetwork(){
            completed(false, nil)
        }
        else{
            
        }

        guard let searchDate = currentDate(asString: true, dateToUse: Date(), toFirestoreFormat: true).0 else{return}
        var query: Query! = nil
        //REMOVE LATER
        
        if fromInterval == ""{
            query = Firestore.firestore().collectionGroup("Chats").whereField("UID", in: myFollowing).whereField("Timestamp", isLessThanOrEqualTo: searchDate).limit(to: 8).order(by: "Timestamp", descending: true)
        }
        else{
            query = Firestore.firestore().collectionGroup("Chats").whereField("UID", in: myFollowing).whereField("Timestamp", isLessThan: fromInterval).limit(to: 8).order(by: "Timestamp", descending: true)
        }
        
        query.getDocuments(completion: { (snapDocuments, err) in
            
            if err != nil {
                print("Error getting documents: \(err!)")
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
                        self.downloader.cancelAllDownloads()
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
                                self.loadedchats.append(GroupChat(uid: uid, isPic: true, picID: snap.documentID, chatCaption: caption, fullName: nil, username: nil, imageData: nil, userImage: nil, chatID: snap.documentID, userImageID: nil, timestamp: timestamp, isActive: false, index: index, activeTime: activeTime, activeTimeDiff: nil,  timestampDiff: nil, fromCache: false, imageHeight: localImageHeight, isPortrait: imageWidth?.isLess(than: imageHeight ?? 0)))
                            }
                            self.tableView.performBatchUpdates({
                                self.tableView.insertRows(at: [IndexPath(row: self.loadedchats.count - 1, section: 0)], with: .none)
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
   
    
    var cellHeights: [IndexPath: CGFloat] = [:]
    
    ///* Dynamic Cell Sizing *///
    override func tableView(_ tableView: UITableView, willDisplay cell: UITableViewCell, forRowAt indexPath: IndexPath) {
        ///For every cell, retrieve the height value and store it in the dictionary
        if tableView == self.tableView{
            cellHeights[indexPath] = cell.frame.size.height
        }
    }
    

    override func tableView(_ tableView: UITableView, estimatedHeightForRowAt indexPath: IndexPath) -> CGFloat {
        return cellHeights[indexPath] ?? 100
    }
    
    
    
    //LOAD COMMENTER'S PROFILE PICTURE INTO THE COMMENT CELL
    
    var chatToOpen = GroupChat()

    
    override func viewWillDisappear(_ animated: Bool) {
        
    }
    
    override func viewDidAppear(_ animated: Bool) {
        
    }
    
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(true)
        self.selectedUser = nil

        if let indexPath = FeedVC.searchTable.indexPathForSelectedRow{
            FeedVC.searchTable.deselectRow(at: indexPath, animated: true)
        }
        
        if self.loadedUsers.contains(where: {$0.username.isEmpty || $0.fullName.isEmpty || $0.dp == nil}){
            self.loadedUsers.removeAll()
            FeedVC.searchBar.text?.removeAll()
            DispatchQueue.main.async {
                FeedVC.searchTable.reloadData()
            }
        }
    }
   
    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        
        if tableView == self.tableView{
            chatToOpen = self.loadedchats[indexPath.row]
            self.performSegue(withIdentifier: "ToChat", sender: nil)
        }
        else if tableView == FeedVC.searchTable{
            self.selectedUser = self.loadedUsers[indexPath.row]
            if selectedUser?.uid == userInfo.uid{
                self.performSegue(withIdentifier: "toProfileFromSearch", sender: nil)
            }
            else{
                self.performSegue(withIdentifier: "ToFriend", sender: nil)
            }
        }
    }
    
    // MARK: - Navigation
    
    // In a storyboard-based application, you will often want to do a little preparation before navigation
    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        
        if segue.destination as? UINavigationController != nil{

        }
        else if let friend = segue.destination as? FriendVC{
            friend.friendInfo = selectedUser!
        }
        
        if let full = segue.destination as? ChatVC{
            full.chatInfo = chatToOpen
        }
 
    }
    
    deinit {
        downloader.invalidateSessionAndCancel(true)
    }
    
}


extension UITableView{
    
    func loadUserHeaderFromNib() -> ProfileHeaderView?{
        let profileHeaderView = UINib(
            nibName: "ProfileHeaderView",
            bundle: nil
        ).instantiate(withOwner: nil, options: nil)[0] as? ProfileHeaderView
        self.tableHeaderView = profileHeaderView
        return profileHeaderView
    }
}

extension UIViewController{
    
    func loadUserInfo(){
        
        //UserDefaults.standard.set("vK39Da3RIGVGsgBgpdkj0CWdtdW2", forKey: "UID") //Arta
        //UserDefaults.standard.set("tl1oOs1NXdeHsium7ZygweBc7YO2", forKey: "UID") //Arvin
        //UserDefaults.standard.set("te7lsnwiPUMyj85O4Q5Tkvuu3VH3", forKey: "UID") //Dad

        let uid = UserDefaults.standard.string(forKey: "UID")!
        userInfo.uid = uid

        let username = UserDefaults.standard.string(forKey: "USERNAME") ?? "null"
        userInfo.username = username
        let fullname = UserDefaults.standard.string(forKey: "FULLNAME") ?? "null"
        userInfo.fullName = fullname

        let profilePic = self.loadImage(withName: "PROFILE_PICTURE", type: "UserDP") ?? defaultDP!
        userInfo.dp = profilePic
        
        if let bio = UserDefaults.standard.string(forKey: "BIO"){
            userInfo.bio = bio
        }
        if let dpID = UserDefaults.standard.string(forKey: "DP_ID"){
            
            userInfo.dpID = dpID
        }
        if let notifID = UserDefaults.standard.string(forKey: "NOTIF_ID"){
            userInfo.notifID = notifID
        }
    }
}
