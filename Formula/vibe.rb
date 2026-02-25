class Vibe < Formula
  desc "Vibe coding workspace manager — tmux + Claude Code"
  homepage "https://github.com/yourusername/vibe"
  url "https://github.com/yourusername/vibe/archive/refs/tags/v0.1.0.tar.gz"
  sha256 "PLACEHOLDER"
  license "MIT"

  depends_on "tmux"

  def install
    bin.install "vibe"
  end
end
