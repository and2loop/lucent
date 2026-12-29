// SPDX-License-Identifier: GPL-3.0-or-later
// A slider in a page that scrolls: the wheel moves the page, not the value, until
// the pointer is moved on purpose. checks/default.nix puts Slider.qml next to this.
import QtQuick
import QtTest

Item {
    width: 400
    height: 300

    Flickable {
        id: page
        anchors.fill: parent
        contentHeight: 1200
        Slider {
            id: inPage
            y: 330
            compact: true
            onMove: v => val = v
        }
    }
    Slider {
        id: alone
        y: 250
        width: 100
        compact: true
        visible: false
        onMove: v => val = v
    }

    TestCase {
        name: "SliderWheel"
        when: windowShown

        function init() {
            alone.visible = false
            page.contentY = 0
            inPage.val = 50
            alone.val = 50
            mouseMove(page, 5, 5)
        }
        function notch(x, y) {
            mouseWheel(page, x, y, 0, -120)
            tryVerify(() => !page.moving && !page.flicking)
        }

        function test_page_scrolls_over_the_slider() {
            mouseMove(page, 200, 160)
            for (var i = 0; i < 6; i++)
                notch(200, 160)
            verify(page.contentY > 100)
            compare(inPage.val, 50)
        }
        function test_the_shake_of_the_wheel_is_not_intent() {
            page.contentY = 185
            mouseMove(page, 200, 160)
            wait(350)
            mouseMove(page, 202, 161)
            var before = page.contentY
            notch(202, 161)
            compare(inPage.val, 50)
            verify(page.contentY > before)
        }
        function test_moving_over_it_takes_the_wheel() {
            page.contentY = 185
            wait(350)
            mouseMove(page, 200, 160)
            mouseMove(page, 215, 160)
            mouseMove(page, 230, 160)
            notch(230, 160)
            compare(inPage.val, 45)
            compare(page.contentY, 185)
            notch(230, 160)
            compare(inPage.val, 40)
        }
        function test_leaving_gives_it_back() {
            page.contentY = 185
            wait(350)
            mouseMove(page, 200, 160)
            mouseMove(page, 230, 160)
            mouseMove(page, 230, 40)
            mouseMove(page, 230, 160)
            notch(230, 160)
            compare(inPage.val, 50)
        }
        function test_without_a_page_it_always_works() {
            alone.visible = true
            mouseMove(alone, 50, 15)
            mouseWheel(alone, 50, 15, 0, -120)
            compare(alone.val, 45)
        }
    }
}
