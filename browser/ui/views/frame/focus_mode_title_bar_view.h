/* Copyright (c) 2026 The Brave Authors. All rights reserved.
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this file,
 * You can obtain one at https://mozilla.org/MPL/2.0/. */

#ifndef BRAVE_BROWSER_UI_VIEWS_FRAME_FOCUS_MODE_TITLE_BAR_VIEW_H_
#define BRAVE_BROWSER_UI_VIEWS_FRAME_FOCUS_MODE_TITLE_BAR_VIEW_H_

#include <string>

#include "base/callback_list.h"
#include "base/memory/raw_ptr.h"
#include "base/memory/weak_ptr.h"
#include "ui/base/metadata/metadata_header_macros.h"
#include "ui/gfx/text_constants.h"
#include "ui/views/view.h"

class GURL;

namespace content {
class WebContents;
}  // namespace content

namespace views {
class ImageView;
class Label;
}  // namespace views

// Small title bar shown at the top of the browser window when Focus Mode is
// enabled. Displays the active tab's favicon followed by the formatted host
// (omits https://, trivial subdomains, and trims after the host).
class FocusModeTitleBarView : public views::View {
  METADATA_HEADER(FocusModeTitleBarView, views::View)

 public:
  FocusModeTitleBarView();
  FocusModeTitleBarView(const FocusModeTitleBarView&) = delete;
  FocusModeTitleBarView& operator=(const FocusModeTitleBarView&) = delete;
  ~FocusModeTitleBarView() override;

  // Points this view at the given WebContents. `web_contents` may be null.
  void SetWebContents(content::WebContents* web_contents);

  // Returns the formatted display string used for `url`. Strips https://,
  // trivial subdomains, anything after the host, and rewrites a `chrome://`
  // scheme to `brave://`.
  static std::u16string FormatDomain(const GURL& url);

  std::u16string_view GetDomainTextForTesting() const;
  bool IsFaviconVisibleForTesting() const;
  gfx::ElideBehavior GetElideBehaviorForTesting() const;

 private:
  void Update();

  raw_ptr<views::ImageView> favicon_image_ = nullptr;
  raw_ptr<views::Label> domain_label_ = nullptr;
  base::WeakPtr<content::WebContents> web_contents_;
  base::CallbackListSubscription tab_ui_updated_subscription_;
};

#endif  // BRAVE_BROWSER_UI_VIEWS_FRAME_FOCUS_MODE_TITLE_BAR_VIEW_H_
