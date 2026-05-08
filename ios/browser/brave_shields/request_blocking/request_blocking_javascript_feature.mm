// Copyright (c) 2026 The Brave Authors. All rights reserved.
// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this file,
// You can obtain one at https://mozilla.org/MPL/2.0/.

#include "brave/ios/browser/brave_shields/request_blocking/request_blocking_javascript_feature.h"

#include <optional>

#include "base/functional/bind.h"
#include "base/functional/callback.h"
#include "base/functional/callback_forward.h"
#include "base/values.h"
#include "brave/ios/browser/brave_shields/request_blocking/request_blocking_delegate.h"
#include "brave/ios/browser/brave_shields/request_blocking/request_blocking_tab_helper.h"
#include "components/prefs/pref_service.h"
#include "ios/chrome/browser/shared/model/profile/profile_ios.h"
#include "ios/web/public/js_messaging/java_script_feature.h"
#include "ios/web/public/js_messaging/script_message.h"
#include "ios/web/public/js_messaging/web_frame.h"
#include "ios/web/public/js_messaging/web_frames_manager.h"
#include "ios/web/public/navigation/navigation_item.h"
#include "ios/web/public/navigation/navigation_manager.h"
#include "ios/web/public/web_state.h"
#include "net/base/apple/url_conversions.h"
#include "net/base/registry_controlled_domains/registry_controlled_domain.h"
#include "url/gurl.h"

namespace {

constexpr char kScriptName[] = "request_blocking";
constexpr char kScriptHandlerName[] = "RequestBlockingMessageHandler";
constexpr char kMessageResourceTypeKey[] = "resourceType";
constexpr char kMessageResourceURLKey[] = "resourceURL";

}  // namespace

RequestBlockingJavaScriptFeature::RequestBlockingJavaScriptFeature()
    : JavaScriptFeature(
          web::ContentWorld::kPageContentWorld,
          {FeatureScript::CreateWithFilename(
              kScriptName,
              FeatureScript::InjectionTime::kDocumentStart,
              FeatureScript::TargetFrames::kMainFrame,
              FeatureScript::ReinjectionBehavior::kInjectOncePerWindow)}) {}

RequestBlockingJavaScriptFeature::~RequestBlockingJavaScriptFeature() = default;

// static
RequestBlockingJavaScriptFeature*
RequestBlockingJavaScriptFeature::GetInstance() {
  static base::NoDestructor<RequestBlockingJavaScriptFeature> instance;
  return instance.get();
}

std::optional<std::string>
RequestBlockingJavaScriptFeature::GetScriptMessageHandlerName() const {
  return kScriptHandlerName;
}

bool RequestBlockingJavaScriptFeature::GetFeatureRepliesToMessages() const {
  return true;
}

void RequestBlockingJavaScriptFeature::ScriptMessageReceivedWithReply(
    web::WebState* web_state,
    const web::ScriptMessage& message,
    ScriptMessageReplyCallback callback) {
  auto reply_handler = base::BindOnce(
      [](ScriptMessageReplyCallback handler, bool should_redirect) {
        base::Value value(should_redirect);
        std::move(handler).Run(&value, nil);
      },
      std::move(callback));

  const base::DictValue* script_dict =
      message.body() ? message.body()->GetIfDict() : nullptr;
  if (!script_dict) {
    std::move(reply_handler).Run(false);
    return;
  }

  const std::string* resource_type_string =
      script_dict->FindString(kMessageResourceTypeKey);
  if (!resource_type_string) {
    std::move(reply_handler).Run(false);
    return;
  }

  const std::string* resource_url_string =
      script_dict->FindString(kMessageResourceURLKey);
  if (!resource_url_string) {
    std::move(reply_handler).Run(false);
    return;
  }

  const GURL resource_url(*resource_url_string);
  if (!resource_url.is_valid()) {
    std::move(reply_handler).Run(false);
    return;
  }

  // TODO: Add other checks from RequestBlockingContentScriptHandler?

  auto* tab_helper = RequestBlockingTabHelper::FromWebState(web_state);

  // TODO: use security_origin
  // https://source.chromium.org/chromium/chromium/src/+/f25be9b3246ed08b4b853435b40eb3380dc0e7bb
  const std::optional<GURL>& window_origin_url = message.request_url();
  if (!window_origin_url) {
    std::move(reply_handler).Run(false);
    return;
  }

  // Ensure we check that the stats we're tracking is still for the same page.
  // Some web pages (like youtube) like to rewrite their main frame urls so we
  // check the source etld+1 against the tab url etld+1. For subframes which
  // may use different etld+1 than the main frame (e.g. `reddit.com` and
  // `redditmedia.com`) we simply check the known subframe URLs on this page.
  const std::string tab_base_domain =
      net::registry_controlled_domains::GetDomainAndRegistry(
          web_state->GetVisibleURL(),
          net::registry_controlled_domains::INCLUDE_PRIVATE_REGISTRIES);
  const std::string window_base_domain =
      net::registry_controlled_domains::GetDomainAndRegistry(
          *window_origin_url,
          net::registry_controlled_domains::INCLUDE_PRIVATE_REGISTRIES);
  const bool is_known_subframe =
      tab_helper && tab_helper->GetSubframeURLs().count(*window_origin_url) > 0;
  if (!(tab_base_domain == window_base_domain || is_known_subframe)) {
    std::move(reply_handler).Run(false);
    return;
  }

  id<RequestBlockingDelegate> delegate =
      tab_helper ? tab_helper->GetDelegate() : nil;

  if ([delegate respondsToSelector:@selector
                (shouldBlockRequestURL:sourceURL:resourceType:completion:)]) {
    __block auto handler = std::move(reply_handler);
    [delegate
        shouldBlockRequestURL:net::NSURLWithGURL(resource_url)
                    sourceURL:net::NSURLWithGURL(resource_url)
                 resourceType:[NSString
                                  stringWithUTF8String:resource_type_string
                                                           ->c_str()]
                   completion:^(BOOL should_block) {
                     std::move(handler).Run(should_block);
                   }];
  } else {
    std::move(reply_handler).Run(false);
  }

  return;
}
