cask "keepclean" do
  version "1.1.0"
  sha256 :no_check # replaced by the release workflow

  url "https://github.com/adhamhaithameid/KeepClean/releases/download/v#{version}/KeepClean-universal.dmg"
  name "KeepClean"
  desc "Disable the built-in keyboard and trackpad while cleaning your Mac"
  homepage "https://keepclean.adhamhaithameid.is-a.dev/"

  auto_updates true
  depends_on macos: ">= :monterey"

  app "KeepClean.app"

  zap trash: "~/Library/Preferences/com.adhamhaithameid.keepclean.plist"

  caveats <<~EOS
    KeepClean is not notarized by Apple. If macOS blocks the first launch, open
    System Settings > Privacy & Security and click "Open Anyway".
  EOS
end
