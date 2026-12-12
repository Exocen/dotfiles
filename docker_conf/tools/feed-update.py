#!/usr/bin/python3
# Atom feed of hosts status and notifications (displayed by nginx_certbot/static-html/index.html).
# notif/update/remove only drop a file in a directory, read by the loop: the loop is the only
# one to write atom.xml.
import logging
import os
import re
import socket
import sys
import time
import uuid
import xml.etree.ElementTree as ET
from datetime import datetime, timedelta, timezone

LOG = logging.getLogger("Feed-Update")
logging.basicConfig(level=logging.INFO)

ATOM_PATH = "/docker-data/nginx/static/atom.xml"
FEED_UPDATE_LOCATION = "/var/tmp/feed/updates/"
FEED_REMOVE_LOCATION = "/var/tmp/feed/removals/"
NOTIFICATION_UPDATE_LOCATION = "/var/tmp/feed/notifications/"

# MAX_ONLINE_AGE in index.html depends on these two
LOOP_INTERVAL = 900
OFFLINE_DELAY = timedelta(hours=1)
MAX_NOTIFICATIONS = 50
MAX_NOTIFICATION_AGE = timedelta(days=30)

USAGE = """Usage: feed-update [ loop | notif | update | remove ]
 loop                 -> run check loop
 notif TITLE MESSAGE  -> add a notification
 update HOST          -> update/add given host
 remove HOST          -> remove given host (comes back if it is updated again)"""
COMMAND_ARGS = {"loop": 0, "notif": 2, "update": 1, "remove": 1}

XMLD = "http://www.w3.org/2005/Atom"
NS = {"": XMLD}
ET.register_namespace("", XMLD)

# Characters forbidden in XML 1.0, even escaped: a single one makes the whole feed unreadable
XML_FORBIDDEN = re.compile(r"[^\t\n\r\x20-\uD7FF\uE000-\uFFFD\U00010000-\U0010FFFF]")


class Main:
    @staticmethod
    def genId():
        return "urn:uuid:" + str(uuid.uuid4())

    @staticmethod
    def genTime(timestamp=None):
        # Given timestamp (default: now) in the feed format
        if timestamp is None:
            timestamp = time.time()
        return datetime.fromtimestamp(int(timestamp)).astimezone().isoformat()

    @staticmethod
    def cleanText(text):
        # Single line, without the characters forbidden in XML
        return " ".join(XML_FORBIDDEN.sub("", text).split())

    @staticmethod
    def findOrCreate(element, subelement_str):
        subelement = element.find(subelement_str, NS)
        if subelement is None:
            subelement = ET.SubElement(element, f"{{{XMLD}}}{subelement_str}")
        return subelement

    @staticmethod
    def getUpdated(entry):
        # Date of an entry, an unreadable one is considered as very old
        text = entry.findtext("updated", "", NS)
        try:
            return datetime.fromisoformat(text).astimezone()
        except (ValueError, OverflowError) as exception:
            LOG.error(f"Error parsing updated time: {exception}")
            return datetime.min.replace(tzinfo=timezone.utc)

    @staticmethod
    def isOlderThan(entry, age):
        return datetime.now(timezone.utc) - Main.getUpdated(entry) > age

    @staticmethod
    def checkPath():
        # atom.xml is created at the first start of nginx_certbot (pre-start.sh)
        for i in range(1, 6):
            if os.path.isfile(ATOM_PATH):
                return
            LOG.info(f"{ATOM_PATH} not detected, waiting ({i})")
            time.sleep(300)
        if not os.path.isfile(ATOM_PATH):
            sys.exit(f"{ATOM_PATH} not detected, exiting")

    @staticmethod
    def takeFiles(directory):
        # Read and remove waiting files, return a list of (name, mtime, content), oldest first
        files = []
        try:
            names = os.listdir(directory)
        except FileNotFoundError:
            # Empty for a long time: removed by systemd-tmpfiles, created again by the commands
            return files
        for name in names:
            # Hidden: still being written (see dropFile)
            if name.startswith("."):
                continue
            path = os.path.join(directory, name)
            try:
                mtime = os.path.getmtime(path)
                with open(path, encoding="utf-8", errors="replace") as file:
                    content = file.read()
                os.remove(path)
            except OSError as exception:
                # Only this file is skipped, the next ones are still read
                LOG.error(f"Error trying to read {path}: {exception}")
                continue
            files.append((name, mtime, content))
        return sorted(files, key=lambda file: file[1])

    @staticmethod
    def dropFile(directory, name, content=""):
        # Written under a hidden name then renamed: the loop never reads a partial file
        tmp_path = os.path.join(directory, f".{uuid.uuid4()}")
        with open(tmp_path, "w", encoding="utf-8") as file:
            file.write(content)
        os.replace(tmp_path, os.path.join(directory, name))

    @staticmethod
    def checkHost(host):
        # The host is used as a file name
        if not host or "/" in host or host.startswith("."):
            sys.exit(f"Invalid host: {host!r}")

    def __init__(self):
        for directory in (
            FEED_UPDATE_LOCATION,
            FEED_REMOVE_LOCATION,
            NOTIFICATION_UPDATE_LOCATION,
        ):
            os.makedirs(directory, exist_ok=True)
        self.feed_tree = None
        self.tree = None
        self.tree_updated = False
        self.host = socket.gethostname()

    def importTree(self):
        # Import existing ATOM_PATH, or create a new one
        try:
            self.tree = ET.parse(ATOM_PATH)
            self.feed_tree = self.tree.getroot()
        except ET.ParseError as exception:
            # Normal at the first start: the initial atom.xml is empty
            LOG.warning(f"{ATOM_PATH} unreadable ({exception}), creating new feed")
            self.feed_tree = ET.Element(f"{{{XMLD}}}feed")
            self.tree = ET.ElementTree(self.feed_tree)
            Main.findOrCreate(self.feed_tree, "title").text = f"{self.host} feed"
            Main.findOrCreate(self.feed_tree, "link").set("rel", "self")
            Main.findOrCreate(self.feed_tree, "updated").text = Main.genTime()
            author = Main.findOrCreate(self.feed_tree, "author")
            Main.findOrCreate(author, "name").text = self.host
            Main.findOrCreate(self.feed_tree, "id").text = Main.genId()
            self.tree_updated = True
        link = Main.findOrCreate(self.feed_tree, "link")
        link.set("href", f"https://{self.host}/atom.xml")

    def setUpdated(self):
        # Feed modified: to be written at the end of the loop
        Main.findOrCreate(self.feed_tree, "updated").text = Main.genTime()
        self.tree_updated = True

    def getEntries(self, term):
        # Entries of a category: "update" (hosts) or "notif"
        return [
            entry
            for entry in self.feed_tree.findall("entry", NS)
            if any(cat.get("term") == term for cat in entry.findall("category", NS))
        ]

    def getHostEntries(self, host):
        return [
            entry
            for entry in self.getEntries("update")
            if entry.findtext("title", "", NS) == host
        ]

    def createEntry(self, term, title, summary, updated):
        entry = ET.SubElement(self.feed_tree, f"{{{XMLD}}}entry")
        Main.findOrCreate(entry, "title").text = title
        Main.findOrCreate(entry, "category").set("term", term)
        Main.findOrCreate(entry, "link").set("href", f"https://{self.host}/#status")
        Main.findOrCreate(entry, "id").text = Main.genId()
        Main.findOrCreate(entry, "updated").text = updated
        Main.findOrCreate(entry, "summary").text = summary
        self.setUpdated()

    def removeEntry(self, entry):
        self.feed_tree.remove(entry)
        self.setUpdated()

    def setStatus(self, entry, status, updated):
        # A new id on each status change: displayed as a new entry by feed readers
        summary = Main.findOrCreate(entry, "summary")
        if summary.text != status:
            LOG.info(f"{entry.findtext('title', '', NS)} switch to {status}")
            summary.text = status
            Main.findOrCreate(entry, "id").text = Main.genId()
        Main.findOrCreate(entry, "updated").text = updated
        Main.findOrCreate(entry, "link").set("href", f"https://{self.host}/#status")
        self.setUpdated()

    def removeHosts(self):
        for name, _, _ in Main.takeFiles(FEED_REMOVE_LOCATION):
            entries = self.getHostEntries(Main.cleanText(name))
            LOG.info(f"Removing host {name} ({len(entries)} found)")
            for entry in entries:
                self.removeEntry(entry)

    def updateHosts(self):
        # Update or add the hosts seen since the last check
        for name, mtime, _ in Main.takeFiles(FEED_UPDATE_LOCATION):
            host = Main.cleanText(name)
            updated = Main.genTime(mtime)
            LOG.info(f"New update detected: {host} ({updated})")
            entries = self.getHostEntries(host)
            if not entries:
                self.createEntry("update", host, "online", updated)
                continue
            self.setStatus(entries[0], "online", updated)
            for duplicate in entries[1:]:
                self.removeEntry(duplicate)

    def addNotifications(self):
        # First line: title, the rest: message
        for name, mtime, content in Main.takeFiles(NOTIFICATION_UPDATE_LOCATION):
            title, _, message = content.partition("\n")
            title = Main.cleanText(title)
            if not title:
                LOG.error(f"Notification {name} ignored, no title: {content!r}")
                continue
            LOG.info(f"New notification detected: {title}")
            self.createEntry(
                "notif", title, Main.cleanText(message), Main.genTime(mtime)
            )

    def checkExpiredHosts(self):
        # Online hosts without new update for too long -> offline
        for entry in self.getEntries("update"):
            if entry.findtext("summary", "", NS) != "offline" and Main.isOlderThan(
                entry, OFFLINE_DELAY
            ):
                self.setStatus(entry, "offline", Main.genTime())

    def cleanNotifs(self):
        # Remove notifications too old, then the oldest ones if there are too many.
        # Hosts are kept: an offline one stays displayed until "feed-update remove"
        for entry in self.getEntries("notif"):
            if Main.isOlderThan(entry, MAX_NOTIFICATION_AGE):
                LOG.info(f"Notification expired: {entry.findtext('title', '', NS)}")
                self.removeEntry(entry)
        entries = sorted(self.getEntries("notif"), key=Main.getUpdated)
        for entry in entries[: max(0, len(entries) - MAX_NOTIFICATIONS)]:
            LOG.info(f"Too many notifications: {entry.findtext('title', '', NS)}")
            self.removeEntry(entry)

    def writeFeedTree(self):
        # Temp file in the same directory, then renamed: nginx never serves a partial feed
        LOG.info(f"Writing new feed to {ATOM_PATH}")
        directory, name = os.path.split(ATOM_PATH)
        tmp_path = os.path.join(directory, f".{name}.tmp")
        self.tree.write(tmp_path, encoding="utf-8", xml_declaration=True)
        os.replace(tmp_path, ATOM_PATH)

    def check(self):
        self.removeHosts()
        self.updateHosts()
        self.addNotifications()
        self.checkExpiredHosts()
        self.cleanNotifs()

        # If changes write new atom.xml
        if self.tree_updated:
            try:
                self.writeFeedTree()
                self.tree_updated = False
            except OSError as exception:
                # Changes are kept in memory, written at the next check
                LOG.error(f"Error trying to write {ATOM_PATH}: {exception}")

    def checkLoop(self):
        LOG.info("Starting feed_update check loop")
        Main.checkPath()
        self.importTree()
        while True:
            self.check()
            time.sleep(LOOP_INTERVAL)

    @staticmethod
    def addNotification(title, summary):
        # Create a new notification for the check loop
        title = Main.cleanText(title)
        if not title:
            sys.exit("Empty notification title")
        LOG.info(f"Writing notification: {title}")
        Main.dropFile(
            NOTIFICATION_UPDATE_LOCATION,
            str(time.time_ns()),
            f"{title}\n{Main.cleanText(summary)}",
        )

    @staticmethod
    def addUpdate(host):
        # Create a new status update for the check loop
        Main.checkHost(host)
        LOG.info(f"Writing host update: {host}")
        Main.dropFile(FEED_UPDATE_LOCATION, host)

    @staticmethod
    def addRemoval(host):
        # Ask the check loop to remove a host, with its waiting update if any
        Main.checkHost(host)
        LOG.info(f"Writing host removal: {host}")
        try:
            os.remove(os.path.join(FEED_UPDATE_LOCATION, host))
        except FileNotFoundError:
            pass
        Main.dropFile(FEED_REMOVE_LOCATION, host)


if __name__ == "__main__":
    command, args = "".join(sys.argv[1:2]), sys.argv[2:]
    if COMMAND_ARGS.get(command) != len(args):
        sys.exit(USAGE)
    try:
        main = Main()
        if command == "loop":
            main.checkLoop()
        elif command == "notif":
            main.addNotification(*args)
        elif command == "update":
            main.addUpdate(*args)
        elif command == "remove":
            main.addRemoval(*args)
    except OSError as os_error:
        LOG.error(f"feed-update {command} failed: {os_error}")
        sys.exit(1)
