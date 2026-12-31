cask "keepclean" do
  version "1.1.0"
  sha256 "ccccda980933bd842e18b0c03ce013a9cfbcd3c6b7b926fad3dff797836f6091"

  url "https://github.com/adhamhaithameid/KeepClean/releases/download/v#{version}/KeepClean-universal.dmg"
  name "KeepClean"
  desc "Disable the built-in keyboard and trackpad while cleaning"
  homepage "https://keepclean.adhamhaithameid.is-a.dev/"

  auto_updates true
  depends_on macos: :monterey

  app "KeepClean.app"

  zap trash: "~/Library/Preferences/com.adhamhaithameid.keepclean.plist"

  caveats <<~EOS
    KeepClean is not notarized by Apple. If macOS blocks the first launch, open
    System Settings > Privacy & Security and click "Open Anyway".
  EOS
end
