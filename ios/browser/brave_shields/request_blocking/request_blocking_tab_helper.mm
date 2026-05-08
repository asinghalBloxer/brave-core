// Copyright (c) 2026 The Brave Authors. All rights reserved.
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this file,
// You can obtain one at https://mozilla.org/MPL/2.0/.

#include "brave/ios/browser/brave_shields/request_blocking/request_blocking_tab_helper.h"

#include "brave/ios/browser/brave_shields/request_blocking/request_blocking_delegate.h"
#include "ios/web/public/web_state.h"
#include "net/base/apple/url_conversions.h"

RequestBlockingTabHelper::RequestBlockingTabHelper(web::WebState* web_state)
    : web::WebStatePolicyDecider(web_state) {}

RequestBlockingTabHelper::~RequestBlockingTabHelper() = default;

void RequestBlockingTabHelper::SetDelegate(
    id<RequestBlockingDelegate> delegate) {
  delegate_ = delegate;
}

id<RequestBlockingDelegate> RequestBlockingTabHelper::GetDelegate() const {
  return delegate_;
}

const std::set<GURL>& RequestBlockingTabHelper::GetSubframeURLs() const {
  return subframe_urls_;
}

// WebStatePolicyDecider
void RequestBlockingTabHelper::ShouldAllowRequest(
    NSURLRequest* request,
    RequestInfo request_info,
    PolicyDecisionCallback callback) {
  if (request_info.target_frame_is_main) {
    main_frame_url_ = net::GURLWithNSURL(request.URL);
    // Clear the current subframe_urls_ if the page changes
    subframe_urls_.clear();
  } else {
    subframe_urls_.insert(net::GURLWithNSURL(request.URL));
  }
  std::move(callback).Run(web::WebStatePolicyDecider::PolicyDecision::Allow());
}

void RequestBlockingTabHelper::ShouldAllowResponse(
    NSURLResponse* response,
    ResponseInfo response_info,
    PolicyDecisionCallback callback) {
  const GURL response_url = net::GURLWithNSURL(response.URL);
  if (response_info.for_main_frame) {
    main_frame_url_ = response_url;
  } else if (!subframe_urls_.contains(response_url)) {
    // first try to remove the old unwanted `http` frame URL
    if (response_url.is_valid() && response_url.SchemeIs("https")) {
      // Remove HTTP version from set if present
      GURL::Replacements http_scheme;
      http_scheme.SetSchemeStr("http");
      GURL http_version = response_url.ReplaceComponents(http_scheme);
      auto it = subframe_urls_.find(http_version);
      if (it != subframe_urls_.end()) {
        subframe_urls_.erase(it);
      }
    }
    subframe_urls_.insert(response_url);
  }
  std::move(callback).Run(web::WebStatePolicyDecider::PolicyDecision::Allow());
}
