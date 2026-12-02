'use strict';
'require view';
'require rpc';
'require ui';
'require poll';

const callStatus = rpc.declare({
	object: 'luci.clienthistory',
	method: 'status'
});

const setLabel = rpc.declare({
	object: 'luci.clienthistory',
	method: 'set_label',
	params: [ 'mac', 'label' ]
});

function duration(seconds) {
	seconds = Math.max(0, seconds || 0);
	const days = Math.floor(seconds / 86400);
	const hours = Math.floor((seconds % 86400) / 3600);
	const minutes = Math.floor((seconds % 3600) / 60);
	if (days)
		return days + '天 ' + hours + '小时';
	if (hours)
		return hours + '小时 ' + minutes + '分钟';
	return minutes + '分钟';
}

function date(value) {
	return value ? new Date(value * 1000).toLocaleString() : '—';
}

return view.extend({
	pollRegistered: false,

	load: function() {
		return callStatus();
	},

	render: function(data) {
		const devices = data?.devices || [];
		const rows = [];

		for (const d of devices) {
			const state = d.is_online
				? E('span', { 'class': 'label success' }, _('在线'))
				: E('span', { 'class': 'label' }, _('离线'));

			rows.push(E('tr', {}, [
				E('td', {}, d.label || d.hostname || 'Unknown'),
				E('td', {}, d.ip || '—'),
				E('td', {}, d.mac),
				E('td', {}, state),
				E('td', {}, d.connection || '—'),
				E('td', {}, date(d.first_online)),
				E('td', {}, date(d.last_online)),
				E('td', {}, date(d.last_offline)),
				E('td', {}, duration(d.current_online)),
				E('td', {}, E('button', {
					'class': 'btn cbi-button cbi-button-action',
					'click': function() {
						const input = E('input', {
							'class': 'cbi-input-text',
							'value': d.label || '',
							'maxlength': '64',
							'style': 'width: 100%'
						});
						ui.showModal(_('编辑设备备注'), [
							E('p', {}, _('可填写设备名称或备注（最多 64 个字符）。')),
							input,
							E('div', { 'class': 'right' }, [
								E('button', {
									'class': 'btn',
									'click': function() {
										setLabel(d.mac, input.value).then(function() {
											ui.hideModal();
											window.location.reload();
										});
									}
								}, _('保存')),
								' ',
								E('button', {
									'class': 'btn',
									'click': function() {
										ui.hideModal();
									}
								}, _('取消'))
							])
						]);
					}
				}, _('编辑'))
			]));
		}

		if (!this.pollRegistered) {
			this.pollRegistered = true;
			const self = this;
			poll.add(function() {
				return callStatus().then(function(next) {
					const root = document.getElementById('clienthistory-root');
					if (root)
						root.replaceWith(self.render(next));
				});
			}, 15);
		}

		return E('div', { 'class': 'cbi-map', 'id': 'clienthistory-root' }, [
			E('h2', {}, _('在线终端与历史记录')),
			E('p', {}, _('状态由路由器后台每 15 秒采集一次。无线在线状态以 hostapd 关联信息为准；有线设备结合邻居表判断，闲置设备可能显示为离线或最近活动。')),
			E('p', {}, _('最近采集时间：') + date(data?.updated)),
			E('div', { 'class': 'table-wrapper' }, [
				E('table', { 'class': 'table' }, [
					E('tr', { 'class': 'tr table-titles' }, [
						E('th', { 'class': 'th' }, _('设备名称 / 备注')),
						E('th', { 'class': 'th' }, _('IP 地址')),
						E('th', { 'class': 'th' }, _('MAC 地址')),
						E('th', { 'class': 'th' }, _('状态')),
						E('th', { 'class': 'th' }, _('连接方式')),
						E('th', { 'class': 'th' }, _('首次上线')),
						E('th', { 'class': 'th' }, _('最近上线')),
						E('th', { 'class': 'th' }, _('最近离线')),
						E('th', { 'class': 'th' }, _('累计在线')),
						E('th', { 'class': 'th' }, _('操作'))
					]),
					rows.length ? rows : [
						E('tr', {}, [
							E('td', { 'colspan': '10', 'class': 'td' }, _('暂时没有采集到终端记录'))
						])
					]
				])
			])
		]);
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
