// Copyright (c) 2026 The Brave Authors. All rights reserved.
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this file,
// You can obtain one at https://mozilla.org/MPL/2.0/.

#include "brave/ios/browser/brave_shields/request_blocking/request_blocking_tab_helper.h"

#include "brave/ios/browser/brave_shields/request_blocking/request_blocking_delegate.h"
#include "ios/web/public/web_state.h"

RequestBlockingTabHelper::RequestBlockingTabHelper(web::WebState* web_state) {}

RequestBlockingTabHelper::~RequestBlockingTabHelper() = default;

void RequestBlockingTabHelper::SetDelegate(
    id<RequestBlockingDelegate> delegate) {
  delegate_ = delegate;
}

id<RequestBlockingDelegate> RequestBlockingTabHelper::GetDelegate() const {
  return delegate_;
}
