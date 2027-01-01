# Local preview only. WEBrick 1.9.2 answers a matching If-Range with
# 304 and no bytes, which interrupts playback when a browser resumes an MP4.
module CameraBlogVideoRanges
  def not_modified?(req, res, mtime, etag)
    validator = req["if-range"]
    return super unless validator && req["range"] && File.extname(@local_path).downcase == ".mp4"

    # A matching validator means send the requested bytes (206).
    # If the video has changed, ignore Range and send the entire file (200).
    matches = validator == etag || validator == mtime.httpdate
    req.header.delete("if-range")
    req.header.delete("range") unless matches
    super
  end
end

Jekyll::Hooks.register :site, :after_init do |site|
  next unless site.config["serving"]

  require "webrick"
  if Gem::Version.new(WEBrick::VERSION) <= Gem::Version.new("1.9.2")
    WEBrick::HTTPServlet::DefaultFileHandler.prepend(CameraBlogVideoRanges)
  end
end
