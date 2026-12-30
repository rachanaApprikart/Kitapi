//
//  EventViewController.swift
//  Kitapi
//
//  Created by Suneel on 04/09/26.
//

import UIKit
import FloatingPanel

class EventViewController: UIViewController {
    
    @IBOutlet weak var activityView: UIView!
    @IBOutlet weak var activityIndicatorView: UIActivityIndicatorView!
    
    @IBOutlet weak var childHeaderView: ChildHeaderView!
    
    private var floatingPanel: FloatingPanelController?

    override func viewDidLoad() {
        super.viewDidLoad()
        self.setEventsScreenUI()
    }
}

//MARK: DELEGATES

extension EventViewController: DisableChildModeDelegate {

    func didDisableChildModeSuccessfully() {

        ChildSessionManager.shared.clearChildModeSession()
        ChildManager.shared.isChildMode = false
        
        self.floatingPanel?.dismiss(animated: true)
        self.floatingPanel = nil
        
        // Navigate/switch to Parent Mode
        self.navigateToParentMode()
    }
    
    fileprivate func navigateToParentMode() {
        guard let sceneDelegate = self.view.window?.windowScene?.delegate as? SceneDelegate,
              let vc = VCManager.openTabBarVC() else {
            return
        }
        sceneDelegate.window?.rootViewController = vc
    }
}


extension EventViewController {
    
    private func setEventsScreenUI() {
        
        self.childHeaderView.onToggleParentMode = { [weak self] iSwitchsOn in
            guard !iSwitchsOn else {
                return
            }
            self?.showMPINPanel()
        }
    }

    
    private func showMPINPanel() {
        guard let contentVC = VCManager.openMPINVC() else { return }
        contentVC.disableDelegate = self
        contentVC.mode = .disable
        let layout = FloatingPanelCustomLayout(state: .half, inset: 0.7)
        self.presentFloatingPanel(with: contentVC, layout: layout)
    }
    
    private func presentFloatingPanel(with contentVC: UIViewController, layout: FloatingPanelLayout) {
        guard floatingPanel == nil else { return }
        
        let fpc = FloatingPanelController()
        fpc.delegate = self
        fpc.set(contentViewController: contentVC)
        
        fpc.surfaceView.appearance.cornerRadius = 25
        fpc.surfaceView.grabberHandle.isHidden = false
        fpc.layout = layout
        fpc.isRemovalInteractionEnabled = true
        fpc.backdropView.dismissalTapGestureRecognizer.isEnabled = true
        fpc.contentMode = .fitToBounds
        
        self.floatingPanel = fpc
        self.present(fpc, animated: true)
    }

    private func showActivityIndicator() {
        self.activityView.isHidden = false
        self.activityIndicatorView.startAnimating()
        self.view.bringSubviewToFront(self.activityView)
    }
    
    private func hideActivityIndicator() {
        self.activityView.isHidden = true
        self.activityIndicatorView.stopAnimating()
        self.view.sendSubviewToBack(self.activityView)
    }
}
extension EventViewController: FloatingPanelControllerDelegate {
    
    func floatingPanelDidRemove(_ fpc: FloatingPanelController) {
        self.floatingPanel = nil
    }
    func floatingPanelDidDismiss(_ fpc: FloatingPanelController) {
        self.floatingPanel = nil
    }
}

