//
//  PhotoLibraryCollectionView.swift
//  Artachat
//
//  Created by Arta Koroushnia on 2019-11-28.
//  Copyright © 2019 ArtaCorp. All rights reserved.
//

import Foundation
import UIKit

class CameraRollView: UICollectionView{
    
    var selectedImage: UIImage!

    override init(frame: CGRect, collectionViewLayout layout: UICollectionViewLayout) {
        super.init(frame: frame, collectionViewLayout: layout)
        self.register(UINib(nibName: "PhotosCell", bundle: nil), forCellWithReuseIdentifier: "PhotosCell")
        self.isScrollEnabled = true
        self.alwaysBounceVertical = true
        self.backgroundColor = .systemBackground
        backgroundView = UIView.init(frame: frame)
           
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
}
