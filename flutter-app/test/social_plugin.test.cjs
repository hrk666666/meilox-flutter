// Exercise the bundled source offline, with no account or network requests.
const {test} = require('node:test');
const assert = require('node:assert/strict');
const {randomBytes} = require('node:crypto');
require('../assets/plugins/netease/index.js');

function start(action, parameters) {
  const context = {
    apiVersion: 1, config: {}, storage: {}, device: {installationId: 'fixture'},
    secureRandomBase64: randomBytes(256).toString('base64'),
  };
  const operation = 'feature.invoke';
  const frame = globalThis.sourcePlugin[operation]({
    feature: 'social', action, parameters,
  }, context);
  assert.ok(frame.request, frame.error);
  return {
    url: frame.request.url,
    payload: JSON.parse(frame.request.body),
    reply(data) {
      const response = {status: 200, body: JSON.stringify({code: 200, data})};
      const next = globalThis.sourcePlugin.onResponse(operation, response, frame.state, context);
      assert.equal(next.error, undefined);
      return next.result;
    },
  };
}

for (const [sortType, sort, cursor] of [
  ['recommended', 99, '0'], ['hot', 2, 'normalHot#0'], ['time', 3, '0'],
]) {
  test('track comments sorted by ' + sortType, () => {
    const page = start('comments', {
      contentType: 'track', contentId: '123', pageNo: 1, pageSize: 20,
      cursor: '', sortType,
    });
    assert.equal(page.payload.threadId, 'R_SO_4_123');
    assert.equal(page.payload.cursor, cursor);
    assert.equal(page.payload.sortType, sort);
    const data = page.reply({
      comments: [{commentId: 17, content: 'hi', user: {nickname: 'tester'}}],
      hasMore: true, cursor: 'next', totalCount: 21,
    }).data;
    assert.equal(data.comments[0].commentId, '17');
    assert.equal(data.comments[0].user.nickname, 'tester');
    assert.equal(data.cursor, 'next');
  });
}

test('playlist cursor and thread are preserved across pages', () => {
  const page = start('comments', {
    contentType: 'playlist', contentId: '123', pageNo: 2,
    pageSize: 20, cursor: 'next', sortType: 'time',
  });
  assert.equal(page.payload.threadId, 'A_PL_0_123');
  assert.equal(page.payload.cursor, 'next');
  assert.equal(page.payload.pageNo, 2);
});

test('floor replies use the parent comment and time', () => {
  const page = start('floorComments', {
    contentType: 'track', contentId: '123', parentCommentId: '17',
    time: -1, limit: 20,
  });
  assert.equal(String(page.payload.parentCommentId), '17');
  assert.equal(page.payload.time, -1);
  assert.equal(page.payload.threadId, 'R_SO_4_123');
});

test('song wiki maps a related playlist and empty sections', () => {
  const page = start('songWiki', {songId: '123'});
  assert.equal(String(page.payload.songId), '123');
  const wiki = page.reply({blocks: [{
    code: 'SONG_PLAY_ABOUT_RELATED_PLAYLIST',
    creatives: [{resources: [{
      resourceType: 'playlist', resourceId: '23',
      uiElement: {mainTitle: {title: 'Favorites'}},
      resourceExt: {playCount: 12},
    }]}],
  }]});
  assert.deepEqual(wiki.similarSongs, []);
  assert.equal(wiki.relatedPlaylists[0].title, 'Favorites');
  assert.equal(wiki.relatedPlaylists[0].id, '23');
});

test('private history retains chronological messages and shared content', () => {
  const operation = 'feature.invoke';
  const context = {
    apiVersion: 2,
    config: {sessionType: 'Web', cookie: 'MUSIC_U=fixture'},
    storage: {},
    device: {installationId: 'fixture'},
    secureRandomBase64: randomBytes(256).toString('base64'),
  };
  const frame = globalThis.sourcePlugin[operation]({
    feature: 'messages',
    action: 'privateMessages',
    parameters: {userId: '42', before: 1600000000000, limit: 30},
  }, context);
  assert.ok(frame.request, frame.error);
  const payload = JSON.parse(frame.request.body);
  assert.equal(String(payload.userId), '42');
  assert.equal(Number(payload.time), 1600000000000);
  const response = globalThis.sourcePlugin.onResponse(operation, {
    status: 200,
    body: JSON.stringify({
      code: 200,
      msgs: [
        {id: 'later', time: 1599999999999, fromUser: {userId: 42, nickname: '联系人'},
          msg: JSON.stringify({msg: '分享', playlist: {id: 77, name: '测试歌单'}})},
        {id: 'earlier', time: 1599999990000, fromUser: {userId: 42, nickname: '联系人'},
          msg: JSON.stringify({msg: '第一条消息'})},
      ],
    }),
  }, frame.state, context);
  assert.equal(response.error, undefined);
  assert.deepEqual(response.result.map(message => message.id), ['earlier', 'later']);
  assert.equal(response.result[1].payload.resource.id, '77');
  assert.equal(response.result[1].payload.resource.kind, 'Playlist');
});
