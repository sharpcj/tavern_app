import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_theme.dart';

/// 社区公约页（对齐 Web CommunityConventionPage）。
///
/// 静态治理文本，注册前可访问。文案原样搬运自 Web 前端，不得自行改写。
class CommunityConventionPage extends StatelessWidget {
  const CommunityConventionPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('社区公约')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tavern 是面向高中同班同学的私密社区。注册和使用本网站，表示你理解并愿意遵守以下公约。',
                style: TextStyle(fontSize: 16, color: AppColors.textContentSoft, height: 1.7),
              ),
              const SizedBox(height: 16),
              _infoBanner('本社区只面向经审核确认的同班同学开放。未经审核通过，不能访问站内内容。'),
              const SizedBox(height: 8),
              _section('一、身份可信', const [
                '注册时必须填写真实姓名，并提交必要的身份确认信息。',
                '不得冒用他人身份、借用账号、转让账号，或邀请无关人员进入社区。',
                '真实姓名用于身份审核、活动实名、管理追溯和必要的安全处理。',
              ]),
              _section('二、访问受限', const [
                '本网站不是公开论坛，不面向互联网公众开放。',
                '未登录、未审核、审核拒绝或被封禁的账号，不能访问动态、活动、相册、通讯录等内部内容。',
                '请勿将站内内容、照片、活动名单或同学资料随意外传。',
              ]),
              _section('三、自愿分享与隐私优先', const [
                '是否完善资料、发布动态、上传照片、参与活动，均由用户自愿决定。',
                '联系方式默认不公开，只有用户主动设置后才会按可见范围展示。',
                '不得强迫、诱导或变相要求他人公开联系方式、家庭情况、工作信息、收入、照片、行程等私人内容。',
              ]),
              _section('四、内容可管、责任可追溯', const [
                '动态、评论、照片说明、活动说明、生日祝福等内容必须遵守社区规则。',
                '普通用户可选择昵称展示，但后台仍保留真实账号，便于举报处理和安全追溯。',
                '管理员可根据规则对不当内容进行隐藏、删除、要求修改、限制发言或封禁账号。',
              ]),
              _section('五、活动必须实名', const [
                '活动发起、报名、接龙、费用确认、现场名单统计等行为必须使用真实姓名。',
                '活动相关事项由发起人、参与者或实际组织者自行负责，平台只提供信息发布和协作工具。',
                '涉及费用时，应清楚说明金额、用途、收款人、退款规则和公示方式。',
              ]),
              _section('六、不提供私信和小群', const [
                '本网站不提供站内私信、小群、群聊、临时讨论组或点对点聊天。',
                '确需私下联系的同学，可在双方自愿前提下，通过各自选择的外部联系方式沟通。',
                '通过外部联系方式产生的沟通、交易、借款、合作等行为，属于用户个人行为。',
              ]),
              _section('七、禁止事项', const [
                '禁止泄露他人手机号、微信号、住址、工作单位、家庭情况、健康情况等个人隐私。',
                '禁止发布攻击辱骂、谣言诽谤、违法违规、诈骗诱导、恶意链接、广告刷屏等内容。',
                '禁止恶意举报、干扰活动报名或投票、绕过权限访问后台或他人数据。',
                '禁止利用站内内容诱导他人进入高风险群组、投资群、借款群或营销群。',
              ]),
              _section('八、举报、处理与申诉', const [
                '动态、评论、照片、活动说明和生日祝福均可举报。',
                '管理员处理举报时会结合社区规则、操作日志和具体情况进行判断。',
                '如认为内容被误删或账号被误封，可以向管理员申诉并请求复核。',
              ]),
              _section('九、免责声明与责任边界', const [
                '本网站是同班同学之间自愿参与的内部交流平台，不属于公共媒体平台、商业社交平台、金融交易平台、公益募捐平台或官方组织机构。',
                '用户应对自己发布的文字、图片、评论、活动、投票、接龙等内容负责。发布前应确认内容不侵犯他人隐私、名誉权、肖像权、著作权或其他合法权益。',
                '活动模块仅用于信息发布、报名、投票和组织协作。线下活动的交通、餐饮、费用、安全、保险、现场管理等事项，由活动发起人、参与者或实际组织者自行负责。',
                '如活动涉及收费、AA 制、预付款或代收代付，活动页面应明确金额、用途、收款人、退款规则和费用公示方式。平台不默认承担财务担保责任。',
                '用户在站内发布的外部链接、联系方式或第三方服务信息，由用户自行判断风险。通过外部联系方式产生的沟通、交易、借款、合作等行为，属于用户个人行为。',
                '因技术维护、服务器故障、网络问题、安全风险、管理需要或其他不可控因素，网站可能出现临时不可用、功能调整、数据恢复或服务中止。',
              ]),
              _section('十、使用确认', const []),
              const Text(
                '勾选同意社区公约，即表示你理解本网站的私密社区定位，承诺使用真实身份注册，尊重同学隐私，遵守内容边界，理解上述责任边界，并接受必要的社区治理。',
                style: TextStyle(fontSize: 15, color: AppColors.textContent, height: 1.8),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  ElevatedButton(
                    onPressed: () => context.go(AppRoutes.register),
                    child: const Text('返回注册'),
                  ),
                  const SizedBox(width: 12),
                  TextButton(
                    onPressed: () => context.go(AppRoutes.login),
                    child: const Text('去登录'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoBanner(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 13.5, color: AppColors.textContent, height: 1.6),
            ),
          ),
        ],
      ),
    );
  }

  Widget _section(String title, List<String> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(
          title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
        const SizedBox(height: 10),
        ...items.map(
          (e) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 7, right: 8),
                  child: Icon(Icons.circle, size: 5, color: AppColors.textSecondary),
                ),
                Expanded(
                  child: Text(
                    e,
                    style: const TextStyle(fontSize: 15, color: AppColors.textContent, height: 1.7),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
