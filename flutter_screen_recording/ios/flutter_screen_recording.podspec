#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html
#
Pod::Spec.new do |s|
  s.name             = 'flutter_screen_recording'
  s.version          = '0.0.1'
  s.summary          = 'A new Flutter plugin for record the screen.'
  s.description      = <<-DESC
A new Flutter plugin for record the screen.
                       DESC
  s.homepage         = 'http://example.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Your Company' => 'email@example.com' }
  s.source           = { :path => '.' }
  s.source_files = 'flutter_screen_recording/Sources/flutter_screen_recording/**/*.swift'
  s.dependency 'Flutter'

  s.ios.deployment_target = '13.0'
  s.swift_version = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES' }
end

