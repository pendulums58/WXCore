-- WXDi-D07-007 デウスシールド
-- 【出】：このターン、次とその次にあなたがダメージを受ける場合、代わりにダメージを受けず、ターン終了時まで、このルリグは「【自】：ターン終了時、あなたのデッキの上からカードを５枚トラッシュに置く。」を得る。（ダメージを２回防いだら【自】能力を２つ得る）
-- 【出】《黒》《無》《無》：このターン、次にあなたがダメージを受ける場合、代わりにダメージを受けず、ターン終了時まで、このルリグは「【自】：ターン終了時、あなたのデッキの上からカードを５枚トラッシュに置く。」を得る。
local s,id=GetID()
-- 「次にダメージを受ける場合、代わりに受けず、…を得る」 n번. 막을 때마다 턴 종료 시 5장(따로 발동, 사이에 리프레시. FAQ 2)
-- 【ランサー】 등 「クラッシュする」 효과는 대미지가 아니다(FAQ 3), 【ダブルクラッシュ】·【アサシン】은 막는다(FAQ 4)
local function shield(e,tp,n)
  local h=e:GetHandler()
  for _=1,n do
    -- [の間] 「このターン、次に」
    local d=Effect.CreateEffect(h)
    d:SetType(EFFECT_TYPE_FIELD)
    d:SetCode(EFFECT_NO_DAMAGE)
    d:SetProperty(EFFECT_FLAG_NEXT_USE)
    d:SetTargetRange(1,0)
    d:SetReset(RESET_PHASE+PHASE_END)
    d:SetOperation(function(e2,tp2)
      -- [まで] ターン終了時まで 루리그가 얻은 【自】(이 턴 종료 시 한 번)
      local done=false
      local t=Effect.CreateEffect(h)
      t:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_TRIGGER_F)
      t:SetDescription(aux.Ability(id,0))
      t:SetCode(EVENT_TURN_END)
      t:SetCondition(function() return not done end)
      t:SetOperation(function(e3,tp3)
        done=true
        Duel.SendToTrash(Duel.GetDecktopGroup(tp3,5),REASON_EFFECT)
      end)
      Duel.RegisterEffect(t,tp2)
    end)
    Duel.RegisterEffect(d,tp)
  end
end
function s.initial_effect(c)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e1:SetDescription(aux.Ability(id,0))
  e1:SetCode(EVENT_ON_PLAY)
  e1:SetOperation(function(e,tp) shield(e,tp,2) end)
  c:RegisterEffect(e1)
  -- 둘 다 발동하면 합계 3번(FAQ 1)
  local e2=Effect.CreateEffect(c)
  e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_TRIGGER_F)
  e2:SetDescription(aux.Ability(id,1))
  e2:SetCode(EVENT_ON_PLAY)
  e2:SetEnaCost("{B}{C}{C}")
  e2:SetOperation(function(e,tp) shield(e,tp,1) end)
  c:RegisterEffect(e2)
end
