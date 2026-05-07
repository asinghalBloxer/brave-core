/* Copyright (c) 2022 The Brave Authors. All rights reserved.
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this file,
 * You can obtain one at https://mozilla.org/MPL/2.0/. */

#include "brave/browser/ui/views/infobars/brave_sync_account_deleted_infobar.h"

#include <algorithm>
#include <memory>
#include <utility>

#include "base/check.h"
#include "build/build_config.h"
#include "chrome/browser/ui/views/chrome_layout_provider.h"
#include "ui/views/controls/button/md_text_button.h"
#include "ui/views/controls/label.h"
#include "ui/views/controls/link.h"
#include "ui/views/view.h"

BraveSyncAccountDeletedInfoBar::BraveSyncAccountDeletedInfoBar(
    std::unique_ptr<ConfirmInfoBarDelegate> delegate)
    : ConfirmInfoBar(std::move(delegate)) {
  DCHECK(
      !(GetDelegate()->GetButtons() & ConfirmInfoBarDelegate::BUTTON_CANCEL));
}

BraveSyncAccountDeletedInfoBar::~BraveSyncAccountDeletedInfoBar() {}

void BraveSyncAccountDeletedInfoBar::Layout(PassKey) {
  LayoutSuperclass<InfoBarView>(this);

  if (ok_button_) {
    ok_button_->SizeToPreferredSize();
  }

  ChromeLayoutProvider* layout_provider = ChromeLayoutProvider::Get();
  int label_spacing = layout_provider->GetDistanceMetric(
      views::DISTANCE_RELATED_LABEL_HORIZONTAL);

  // This used to be handled by `ConfirmInfoBar::NonLabelWidth()`, which got
  // deleted. So, we reimplemen the calculation of the width for the ok button +
  //  label spacing on either side that the label and link cannot occupy. Cancel
  //  button is not supported, as it is DCHECKed in the constructor.
  int non_label_width = 0;
  if (ok_button_) {
    non_label_width += ok_button_->width();
    if (!label_->GetText().empty()) {
      non_label_width += label_spacing;
    }
    if (!link_->GetText().empty()) {
      non_label_width += label_spacing;
    }
  }

  int x = GetStartX();
  Views views;
  views.push_back(label_.get());
  views.push_back(link_.get());
  AssignWidths(&views, std::max(0, GetEndX() - x - non_label_width));

  label_->SetPosition(gfx::Point(x, OffsetY(label_)));
  if (!label_->GetText().empty()) {
    x = label_->bounds().right() + label_spacing;
  }

  link_->SetPosition(gfx::Point(x, OffsetY(link_)));

  DCHECK(!cancel_button_);

  if (ok_button_) {
    ok_button_->SetPosition(
        gfx::Point(GetEndX() - ok_button_->width(), OffsetY(ok_button_)));
  }
}
