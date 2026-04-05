platform :osx, '10.15'

target 'SystemMonitor' do
  use_frameworks!
  pod 'PockKit', :git => 'git@github.com:pock/pockkit.git'
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['MACOSX_DEPLOYMENT_TARGET'] = '10.15'
    end
  end
end
