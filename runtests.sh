#!/usr/bin/env bash
#
# Copyright (C) 2017-2021 CERN.
#
# Zenodo is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License as
# published by the Free Software Foundation; either version 2 of the
# License, or (at your option) any later version.
#
# Zenodo is distributed in the hope that it will be useful, but
# WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the GNU
# General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with Zenodo; if not, write to the Free Software Foundation, Inc.,
# 59 Temple Place, Suite 330, Boston, MA 02111-1307, USA.
#
# In applying this license, CERN does not waive the privileges and immunities
# granted to it by virtue of its status as an Intergovernmental Organization or
# submit itself to any jurisdiction.

set -e
cd databags
mv navigation.json navigation_local.json
mv prefix.ini prefix_local.ini
ln -s navigation_deploy.json navigation.json
ln -s prefix_deploy.ini prefix.ini
cd ..

mv content/ content_root/
ln -s content_root/help content
# configs/atom.ini is only relevant to the blog build: hide
# it until the blog section builds.
mv configs/atom.ini configs/atom.ini.disabled
lektor clean --yes
lektor build
rm content
ln -s content_root/about content
lektor clean --yes
lektor build
rm content
ln -s content_root/blog content
mv configs/atom.ini.disabled configs/atom.ini
# lektor-atom needs [project] url to build the feed's absolute links.
# Inject it only for this build.
sed -i '/^\[project\]$/a url = https://blog.zenodo.org' zenodo-docs-user.lektorproject
lektor clean --yes
lektor build
sed -i '\#^url = https://blog.zenodo.org$#d' zenodo-docs-user.lektorproject
rm content

mv content_root/ content/
rm databags/navigation.json
rm databags/prefix.ini
mv databags/navigation_local.json databags/navigation.json
mv databags/prefix_local.ini databags/prefix.ini
